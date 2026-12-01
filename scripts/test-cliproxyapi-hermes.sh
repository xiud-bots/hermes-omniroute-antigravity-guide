#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="${CLIPROXYAPI_ENV_FILE:-$HOME/.cliproxyapi/.env}"
BASE_URL="${CLIPROXYAPI_BASE_URL:-http://127.0.0.1:8317/v1}"
MODEL="${CLIPROXYAPI_TEST_MODEL:-gemini-4-hydrogen-high}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "[ERRO] Arquivo de credenciais não encontrado: $ENV_FILE"
  exit 1
fi

# shellcheck disable=SC1090
source "$ENV_FILE"

if [[ -z "${CLIPROXYAPI_KEY:-}" ]]; then
  echo "[ERRO] CLIPROXYAPI_KEY não definida em $ENV_FILE"
  exit 1
fi

echo "1) Verificando serviço systemd cliproxyapi.service..."
systemctl --user is-active cliproxyapi.service

echo "2) Consultando catálogo /v1/models em $BASE_URL..."
curl -fsS -H "Authorization: Bearer $CLIPROXYAPI_KEY" "$BASE_URL/models" | grep -q "$MODEL"
echo "   [OK] Modelo $MODEL presente no catálogo."

echo "3) Testando inferência direta em $MODEL..."
RESP=$(curl -fsS "$BASE_URL/chat/completions" \
  -H "Authorization: Bearer $CLIPROXYAPI_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"model\":\"$MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Responda apenas: OK\"}],\"max_tokens\":10}")
echo "   [OK] Resposta HTTP 200 recebida: ${RESP:0:120}..."

echo "4) Testando ponta a ponta via Hermes CLI..."
hermes chat -q "Responda apenas: OK" --oneshot | tail -n 10

echo "✅ Smoke test do CLIProxyAPI + Hermes concluído com sucesso!"
