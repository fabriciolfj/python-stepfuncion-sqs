"""
app.py — Demonstração do padrão WaitForTaskToken com Step Functions + SQS

A mesma aplicação Python assume dois papéis:
  - invoker  : inicia a execução da state machine
  - consumer : consome o SQS, processa e devolve o taskToken

Execute em dois terminais separados:
  python app.py invoker
  python app.py consumer
"""

import json
import sys
import uuid
import logging
import boto3
from botocore.exceptions import ClientError

# ─────────────────────────────────────────────
# Configuração
# ─────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
log = logging.getLogger(__name__)

AWS_REGION          = "us-east-1"
STATE_FIRST_ARN   = "arn:aws:states:us-east-1:848211333647:stateMachine:sf-evento-dev-first"
STATE_SECOND_ARN   = "arn:aws:states:us-east-1:848211333647:stateMachine:sf-evento-dev-second"
SQS_FIRST       = "https://sqs.us-east-1.amazonaws.com/848211333647/sqs-evento-primeira-step"
SQS_SECOND       = "https://sqs.us-east-1.amazonaws.com/848211333647/sqs-evento-segunda-step"

# Clientes boto3
sfn = boto3.client("stepfunctions", region_name=AWS_REGION)
sqs = boto3.client("sqs",           region_name=AWS_REGION)


# ─────────────────────────────────────────────
# INVOKER — inicia a execução da state machine
# ─────────────────────────────────────────────
def invoker(pessoa_id: str, nome: str) -> dict:
    """
    Inicia uma execução da state machine passando id e name da pessoa.
    Retorna imediatamente — não bloqueia aguardando o fim do fluxo.
    """
    payload = {
        "id":   pessoa_id,
        "name": nome,
    }

    execution_name = f"exec-{pessoa_id}-{uuid.uuid4().hex[:8]}"

    log.info("Iniciando execução | name=%s | payload=%s", execution_name, payload)

    response = sfn.start_execution(
        stateMachineArn=STATE_FIRST_ARN,
        name=execution_name,
        input=json.dumps(payload),
    )

    execution_arn = response["executionArn"]
    log.info("Execução criada. ARN: %s", execution_arn)
    log.info("State machine em estado WaitForTaskToken — aguardando consumer...")

    return {"executionArn": execution_arn, "payload": payload}


def consumer(queue: str, poll_interval_seconds: int = 5):

    log.info("Consumer iniciado. Aguardando mensagens em: %s", queue)

    while True:
        try:
            response = sqs.receive_message(
                QueueUrl            = queue,
                MaxNumberOfMessages = 1,
                WaitTimeSeconds     = 20,   # long polling
                AttributeNames      = ["All"],
                MessageAttributeNames = ["All"],
            )
        except ClientError as exc:
            log.error("Erro ao receber mensagem do SQS: %s", exc)
            continue

        mensagens = response.get("Messages", [])
        if not mensagens:
            log.debug("Nenhuma mensagem disponível, aguardando...")
            continue

        for msg in mensagens:
            receipt_handle = msg["ReceiptHandle"]

            try:
                body = json.loads(msg["Body"])
            except json.JSONDecodeError:
                log.error("Body inválido — descartando: %s", msg["Body"])
                _deletar_mensagem(receipt_handle)
                continue

            task_token = body.get("taskToken") if body.get("taskToken") else  body.get("tokenSegundaSm")
            pessoa     = body.get("pessoa", {})

            if not task_token:
                log.error("taskToken ausente na mensagem — descartando")
                _deletar_mensagem(receipt_handle)
                continue

            log.info(
                "Mensagem recebida | pessoa_id=%s | name=%s",
                pessoa.get("id"),
                pessoa.get("name"),
            )

            # ── Processar ──────────────────────────────────────────────────
            try:
                resultado = _processar_pessoa(pessoa)
            except Exception as exc:
                log.error("Falha no processamento: %s", exc)
                _enviar_task_failure(task_token, str(exc))
                _deletar_mensagem(receipt_handle)
                continue

            # ── Fechar o callback da Step Function ─────────────────────────
            _enviar_task_success(task_token, resultado)
            _deletar_mensagem(queue, receipt_handle)


def _processar_pessoa(pessoa: dict) -> dict:
    """
    Simula lógica de negócio sobre os dados da pessoa.
    Lance uma exceção aqui para testar o caminho de falha.
    """
    log.info("Processando pessoa: %s", pessoa)

    # Simulação: enriquecer o registro
    resultado = {
        "id":       pessoa["id"],
        "name":     pessoa["name"],
        "status":   "PROCESSADO",
        "mensagem": f"Pessoa {pessoa['name']} processada com sucesso",
    }

    log.info("Processamento concluído: %s", resultado)
    return resultado


def _enviar_task_success(task_token: str, resultado: dict) -> None:
    """
    Devolve o taskToken para o Step Functions, encerrando o estado WaitForTaskToken
    e avançando para o próximo estado do fluxo.
    """
    log.info("Enviando SendTaskSuccess para o Step Functions...")

    sfn.send_task_success(
        taskToken = task_token,
        output    = json.dumps(resultado),
    )

    log.info("SendTaskSuccess enviado. Execução retomada.")


def _enviar_task_failure(task_token: str, causa: str) -> None:
    """
    Sinaliza falha para o Step Functions, acionando o bloco Catch da state machine.
    """
    log.warning("Enviando SendTaskFailure | causa=%s", causa)

    sfn.send_task_failure(
        taskToken = task_token,
        error     = "ProcessamentoFalhou",
        cause     = causa[:256],  # limite da API
    )


def _deletar_mensagem(queue: str, receipt_handle: str) -> None:
    try:
        sqs.delete_message(
            QueueUrl      = queue,
            ReceiptHandle = receipt_handle,
        )
        log.info("Mensagem deletada da fila.")
    except ClientError as exc:
        log.error("Erro ao deletar mensagem: %s", exc)


# ─────────────────────────────────────────────
# Entrypoint
# ─────────────────────────────────────────────
if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "invoker"

    if modo == "invoker":
        # Exemplo: simula uma pessoa com id e name
        invoker(
            pessoa_id = str(uuid.uuid4()),
            nome      = "Fabricio",
        )

    elif modo == "consumer":
        consumer(SQS_SECOND)

    else:
        print(f"Modo desconhecido: {modo}")
        print("Use: python app.py invoker | consumer")
        sys.exit(1)
