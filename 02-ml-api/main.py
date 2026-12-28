import os
from contextlib import asynccontextmanager
from pathlib import Path

import joblib
import pandas as pd
from fastapi import FastAPI, HTTPException

from schemas import PredictionResponse, StudentFeatures

ARTIFACTS_DIR = Path(os.getenv("ARTIFACTS_DIR", "export"))


# Transform any asyn generator function into a `asynchronous context manager`
# Keeps what it's inside this function in memory during the whole life cycle of the app
# ASGI Protocol requires this to be async
@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.model = joblib.load(ARTIFACTS_DIR / "model.pkl")
    yield


app = FastAPI(title="Student Early Stress Detection API", lifespan=lifespan)


@app.get("/health")
def health_check():
    return {
        "status": "ok",
        "model_loaded": getattr(app.state, "model", None) is not None,
    }


@app.post("/predict", response_model=PredictionResponse)
def predict(features: StudentFeatures):
    # Check if the model is available
    model = getattr(app.state, "model", None)
    if model is None:
        raise HTTPException(status_code=503, detail="Model not loaded/available")

    input_df = pd.DataFrame([features.model_dump()])[list(model.feature_names_in_)]
    model_output = model.predict_proba(input_df)[0][1]
    at_risk = 1 if model_output >= 0.5 else 0
    return PredictionResponse(
        at_risk=at_risk, risk_probability=round(float(model_output), 2)
    )
