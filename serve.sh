# DATA_PARALLEL_SIZE=8
# MODEL_NAME=zai-org/GLM-4.7-Flash
# vllm serve $MODEL_NAME --data-parallel-size $DATA_PARALLEL_SIZE --enable-auto-tool-choice --tool-call-parser glm47 --max-model-len 65632

python -m sglang.launch_server --model-path Qwen/Qwen3.5-27B --port 8000 --tp-size 8 --mem-fraction-static 0.8 --context-length 131072 --reasoning-parser qwen3 --tool-call-parser qwen3_coder

