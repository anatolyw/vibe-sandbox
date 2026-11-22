# AI Endpoint HOWTO

## List models

```bash
# Ensure no double slash; strip trailing slash if present
BASE="${HETZNER_API_BASE_URL%/}"
# If BASE is https://inference.hetzner.com/v1, Hetzner official is .../api/v1 —
# try official first if this fails:
curl -sS "${BASE}/models" \
  -H "Authorization: Bearer ${HETZNER_API_KEY}"
```  
example output:
```json
{"object":"list","data":[{"id":"Qwen/Qwen3.6-35B-A3B","object":"model","created":1791470824,"owned_by":"hetzner","root":"s3://models/qwen36-35b-a3b-fp8","parent":null,"max_model_len":262144},{"id":"Qwen/Qwen3.6-35B-A3B-FP8","object":"model","created":1791470824,"owned_by":"hetzner","root":"s3://models/qwen36-35b-a3b-fp8","parent":null,"max_model_len":262144},{"id":"Qwen/Qwen3.8-27B","object":"model","created":1791274843,"owned_by":"hetzner","root":"s3://models/qwen38-27b-fp8","parent":null,"max_model_len":262144},{"id":"Qwen3.8-27B","object":"model","created":1791274843,"owned_by":"hetzner","root":"s3://models/qwen38-27b-fp8","parent":null,"max_model_len":262144}]}
```

## Use with Graphify if endpoint is not officially supported

```bash
export OPENAI_API_KEY="$HETZNER_API_KEY"
export OPENAI_BASE_URL="$HETZNER_API_BASE_URL"
export OPENAI_MODEL="Qwen/Qwen3.6-35B-A3B-FP8" # paste exact id from curl

graphify . --backend openai --model "$OPENAI_MODEL"
```