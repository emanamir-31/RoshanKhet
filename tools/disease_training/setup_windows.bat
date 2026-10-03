@echo off
setlocal
if not exist .venv-ml (
  py -3.11 -m venv .venv-ml
)
call .venv-ml\Scripts\activate.bat
python -m pip install --upgrade pip
pip install -r requirements-training.txt
echo.
echo Environment ready.
echo Example:
echo python train_local.py --download-kaggle --dataset-root dataset --output training_output
