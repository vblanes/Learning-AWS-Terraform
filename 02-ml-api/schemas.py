import json
import os
from pathlib import Path
from pydantic import BaseModel, Field, create_model

ARTIFACTS_DIR = Path(os.getenv("ARTIFACTS_DIR", "export"))
TYPE_MAP = {"int": int, "float": float}

def build_input_schema() -> type[BaseModel]:
    """
    Using a JSON with the description of the variables and their ranges
    that we generated with the model, build a pydantinc validator
    so we have validation and swagger
    """
    raw_json = json.loads((ARTIFACTS_DIR / "feature_schema.json").read_text())
    # change it to the format need by pydantic
    fields = {}
    for name, meta_info in raw_json.items():
        fields[name] =  (TYPE_MAP[meta_info["type"]], 
                         Field(
                            ...,
                         description=f"Training range: \
                        [{meta_info['min']}, {meta_info['max']}]",
                        examples=[meta_info["example"]],
                        ),
                        )
    return create_model("StudentFeatures", **fields)

StudentFeatures = build_input_schema()

class PredictionResponse(BaseModel):
    at_risk: bool
    risk_probability: float


 
