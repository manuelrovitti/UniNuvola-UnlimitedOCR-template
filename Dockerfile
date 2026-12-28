FROM quay.io/uninuvola/base:main

# DO NOT EDIT USER VALUE
USER root

## -- ADD YOUR CODE HERE !! -- ##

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

# ---------------------------------------------------------------------------
# 1) Python di sistema: PyTorch 2.6 (CUDA 12.4) + Transformers v5
#    -> PaddleOCR-VL 1.5 + PP-DocLayoutV3 (paddle_vl15_hf.py)
#    + metriche di consumo (nvidia-ml-py, codecarbon)
# ---------------------------------------------------------------------------
RUN (python3 -m pip --version || (apt-get update && apt-get install -y --no-install-recommends python3-pip && rm -rf /var/lib/apt/lists/*)) && \
    python3 -m pip install --no-cache-dir --upgrade pip && \
    python3 -m pip install --no-cache-dir \
        torch==2.6.0 \
        torchvision==0.21.0 \
        --index-url https://download.pytorch.org/whl/cu124 && \
    python3 -m pip install --no-cache-dir \
        "transformers>=5.23.0" \
        accelerate \
        pillow \
        safetensors \
        einops \
        nvidia-ml-py \
        codecarbon

# ---------------------------------------------------------------------------
# 2) Venv per Unlimited-OCR (baidu/Unlimited-OCR): il codice remoto del modello
#    richiede transformers 4.x (usa is_torch_fx_available, rimosso in v5).
#    --system-site-packages riusa torch/torchvision/pillow/nvidia-ml-py/codecarbon
#    del sistema; nel venv viene installato solo ciò che cambia.
#    Uso:  python-unlimited unlimited_ocr_hf.py ...
#      (python-unlimited è uno script wrapper, non un symlink: con un symlink in
#       /usr/local/bin Python non trova pyvenv.cfg e parte come Python di sistema)
#      oppure  source /opt/venv_unlimited/bin/activate
#    In Jupyter: kernel "Python (Unlimited-OCR)".
# ---------------------------------------------------------------------------
RUN python3 -m venv --system-site-packages /opt/venv_unlimited && \
    /opt/venv_unlimited/bin/pip install --no-cache-dir --upgrade pip && \
    /opt/venv_unlimited/bin/pip install --no-cache-dir \
        "transformers==4.57.1" \
        addict \
        easydict \
        einops \
        matplotlib \
        psutil \
        ipykernel && \
    /opt/venv_unlimited/bin/python -m ipykernel install --prefix=/usr/local \
        --name unlimited-ocr --display-name "Python (Unlimited-OCR)" && \
    printf '#!/bin/sh\nexec /opt/venv_unlimited/bin/python "$@"\n' > /usr/local/bin/python-unlimited && \
    chmod +x /usr/local/bin/python-unlimited && \
    python-unlimited -c "import transformers; assert transformers.__version__ == '4.57.1', transformers.__version__" && \
    chown -R jovyan /opt/venv_unlimited

## --------------------------- ##

# DO NOT EDIT USER VALUE
USER jovyan
