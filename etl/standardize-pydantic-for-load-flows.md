# Standardize on Pydantic for Load Flows

Currently there's a mix of `dataclass` use and `dacite` for handling json serialization of objects in load flows for ema, tga, and hc (health canada)

We want to move to using pydantic for all of these

## Completed
- [x] SPIKE: Scope the changes required - 3 files need migration, HC already Pydantic
- [x] Migrate EMA extraction models to Pydantic (196 tests pass)
  - Converted 8 dataclasses to BaseModel in `extraction_models.py`
  - Updated call sites in `load_tasks.py`, `load_flow.py`, `test_load_tasks.py`
  - Removed redundant roundtrip tests from `test_normalizer.py`, `test_ema_loader.py`
- [x] Migrate TGA ingredient extraction models to Pydantic (242 tests pass)
  - Converted 4 dataclasses to BaseModel in `extraction_transformer.py`
  - Removed `test_json_round_trip` from `test_extraction_transformer.py`
- [x] Migrate TGA indication extraction models to Pydantic
  - Converted 4 dataclasses to BaseModel in `indication_transformer.py`
  - Removed `TestSerialization` class from `test_indication_transformer.py`
- [x] Verify no remaining dacite imports in prefect libs
- [x] Address PR review feedback:
  - Added `Field(default_factory=list)` to 19 list fields across EMA/TGA models
  - Moved EMA models to `libs/ema/ema/storage/types.py` (deleted `extraction_models.py`)
  - Moved TGA models to `libs/tga/tga/transformers/types.py` with prefixed names:
    - `TGAIngredientDocumentMetadata`, `TGAIngredientUnit`, `TGAIngredientSubstanceContext`, `TGAIngredientExtraction`
    - `TGAIndicationDocumentMetadata`, `TGAIndicationUnit`, `TGAIndicationClaim`, `TGAIndicationClaimCondition`, `TGAIndicationExtraction`
  - Updated all import sites (7 EMA, 4 TGA + __init__.py)
  - All 450 tests pass (196 EMA + 254 TGA)

## Current Work
None

## Next Steps
None

## SPIKE Findings

### Files to Modify

| File | Models | Notes |
|------|--------|-------|
| `libs/ema/ema/storage/extraction_models.py` | 8 dataclasses | Full migration |
| `libs/tga/tga/transformers/extraction_transformer.py` | ~6 dataclasses | Full migration |
| `libs/tga/tga/transformers/indication_transformer.py` | ~4 dataclasses | 1 already Pydantic |

### No Changes Needed
- **HC** - already uses Pydantic throughout
- **State models** - already Pydantic across all jurisdictions

### Test Impact
- All tests use keyword args (100% compatible with Pydantic)
- No test logic changes needed
- Can DELETE tests that only verify JSON roundtripping (Pydantic handles this)

### Migration Pattern

```python
# BEFORE (dataclass + dacite)
@dataclass
class EMAUnit:
    ref: str
    unit_type: str
    embedding: list[float] | None = None

    def to_json(self) -> str:
        return json.dumps(asdict(self), default=_json_default)

    @classmethod
    def from_json(cls, json_str: str) -> EMAUnit:
        return from_dict(cls, json.loads(json_str), config=_dacite_config)

# AFTER (Pydantic) - no wrapper methods needed
class EMAUnit(BaseModel):
    ref: str
    unit_type: str
    embedding: list[float] | None = None

# Call sites change:
#   extraction.to_json()       → extraction.model_dump_json()
#   EMAUnit.from_json(json_str) → EMAUnit.model_validate_json(json_str)
```
