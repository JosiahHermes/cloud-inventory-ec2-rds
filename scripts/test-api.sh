#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://localhost:3000}"
API_KEY="${2:-}"
SKU="TEST-$(date +%s)"

HEADER_AUTH=()
if [ -n "$API_KEY" ]; then
  HEADER_AUTH=(-H "x-api-key: $API_KEY")
fi

echo "=========================================="
echo "Testing Inventory API: $BASE_URL"
echo "=========================================="

echo ""
echo "[1] GET / (Service Info)"
curl -s -w "\nHTTP Status: %{http_code}\n" "$BASE_URL/"

echo ""
echo "[2] GET /health (Database Connection)"
curl -s -w "\nHTTP Status: %{http_code}\n" "$BASE_URL/health"

echo ""
echo "[3] POST /items (Create Item: $SKU)"
CREATE_RESP=$(curl -s -w "\nHTTP_CODE:%{http_code}" -X POST "$BASE_URL/items" \
  -H "Content-Type: application/json" \
  "${HEADER_AUTH[@]}" \
  -d "{\"sku\":\"$SKU\",\"name\":\"Router Lab Test\",\"quantity\":5,\"status\":\"AVAILABLE\"}")
echo "$CREATE_RESP"

ITEM_ID=$(echo "$CREATE_RESP" | sed -n 's/.*"id":\([0-9]*\).*/\1/p' | head -n 1)
if [ -z "$ITEM_ID" ]; then
  echo "Gagal mengambil ID item dari response POST /items."
  exit 1
fi

echo ""
echo "[4] GET /items (Read All)"
curl -s -w "\nHTTP Status: %{http_code}\n" "${HEADER_AUTH[@]}" "$BASE_URL/items"

echo ""
echo "[5] GET /items/$ITEM_ID (Read One)"
curl -s -w "\nHTTP Status: %{http_code}\n" "${HEADER_AUTH[@]}" "$BASE_URL/items/$ITEM_ID"

echo ""
echo "[6] PUT /items/$ITEM_ID (Update Item)"
curl -s -w "\nHTTP Status: %{http_code}\n" -X PUT "$BASE_URL/items/$ITEM_ID" \
  -H "Content-Type: application/json" \
  "${HEADER_AUTH[@]}" \
  -d '{"quantity":12,"status":"IN_USE"}'

echo ""
echo "[7] POST /items (Negative Test - Invalid Quantity -> Expected 400)"
curl -s -w "\nHTTP Status: %{http_code}\n" -X POST "$BASE_URL/items" \
  -H "Content-Type: application/json" \
  "${HEADER_AUTH[@]}" \
  -d "{\"sku\":\"$SKU-BAD\",\"name\":\"Invalid Item\",\"quantity\":-5,\"status\":\"AVAILABLE\"}"

echo ""
echo "[8] DELETE /items/$ITEM_ID (Delete Item)"
curl -s -w "\nHTTP Status: %{http_code}\n" -X DELETE "${HEADER_AUTH[@]}" "$BASE_URL/items/$ITEM_ID"

echo ""
echo "=========================================="
echo "Semua pengujian selesai!"
echo "=========================================="
