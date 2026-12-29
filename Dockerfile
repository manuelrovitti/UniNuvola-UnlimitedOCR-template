FROM quay.io/uninuvola/base:main

# DO NOT EDIT USER VALUE
USER root

## -- ADD YOUR CODE HERE !! -- ##

# Immagine per Unlimited-OCR (baidu/Unlimited-OCR) con Hugging Face transformers.
# Il codice remoto del modello richiede transformers 4.x (usa is_torch_fx_available,
# rimosso in transformers 5): l'intera immagine usa transformers==4.57.1 (versione
# testata nel model card).
# NB: PaddleOCR-VL 1.5 / PP-DocLayoutV3 (paddle_vl15_hf.py) richiedono transformers>=5
#     e NON funzionano in questa immagine.

# System utilities
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        curl ca-certificates git unzip pciutils && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Nvidia Container Toolkit environment variables to expose the GPU
ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=compute,utility
ENV LD_LIBRARY_PATH=/usr/local/nvidia/lib64:/usr/local/cuda/lib64:$LD_LIBRARY_PATH

# Avoid PEP 668 issues on newer Ubuntu/Debian images if system Python is used
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# PyTorch 2.6 (CUDA 12.4, come il template) + Transformers 4.57.1
# + dipendenze del codice remoto di Unlimited-OCR (addict, easydict, einops, matplotlib, psutil)
# + metriche di consumo (nvidia-ml-py, codecarbon)
RUN (python3 -m pip --version || (apt-get update && apt-get install -y --no-install-recommends python3-pip && rm -rf /var/lib/apt/lists/*)) && \
    python3 -m pip install --no-cache-dir --upgrade pip && \
    python3 -m pip install --no-cache-dir \
        torch==2.6.0 \
        torchvision==0.21.0 \
        --index-url https://download.pytorch.org/whl/cu124 && \
    python3 -m pip install --no-cache-dir \
        "transformers==4.57.1" \
        accelerate \
        pillow \
        safetensors \
        einops \
        addict \
        easydict \
        matplotlib \
        psutil \
        nvidia-ml-py \
        codecarbon && \
    python3 -c "import transformers, torch; assert transformers.__version__ == '4.57.1', transformers.__version__; print('transformers', transformers.__version__, '| torch', torch.__version__)"

## --------------------------- ##

# DO NOT EDIT USER VALUE
USER jovyan
