from fastapi import APIRouter, HTTPException, Query
from typing import List, Dict, Optional
from pydantic import BaseModel, model_validator
from ..services.dialect_trainer import trainer_service, DialectSample, TrainingJob
from ..services.translation import TranslationService

router = APIRouter(prefix="/api/v1/dialects", tags=["Indian Languages & Dialects"])

# All 22 Scheduled Languages of India with Regional Dialects
ALL_INDIAN_LANGUAGES = [
    {
        "code": "kn",
        "name_en": "Kannada",
        "name_native": "ಕನ್ನಡ",
        "region": "Karnataka",
        "dialects": [
            "Standard Bangalore / Mysore",
            "North Karnataka (Hubli / Dharwad / Belagavi)",
            "Coastal / Kundapura Kannada",
            "Havyaka Kannada",
            "Mangalore / Karavali"
        ]
    },
    {
        "code": "hi",
        "name_en": "Hindi",
        "name_native": "हिन्दी",
        "region": "Northern / Central India",
        "dialects": [
            "Standard Khari Boli",
            "Bhojpuri",
            "Awadhi",
            "Haryanvi",
            "Braj Bhasha",
            "Marwari / Rajasthani",
            "Chhattisgarhi"
        ]
    },
    {
        "code": "ta",
        "name_en": "Tamil",
        "name_native": "தமிழ்",
        "region": "Tamil Nadu & Puducherry",
        "dialects": [
            "Central / Thanjavur Standard",
            "Madurai Tamil",
            "Kongu Tamil (Coimbatore / Erode)",
            "Madras Bashai (Chennai)",
            "Tirunelveli / Nellai"
        ]
    },
    {
        "code": "te",
        "name_en": "Telugu",
        "name_native": "తెలుగు",
        "region": "Andhra Pradesh & Telangana",
        "dialects": [
            "Telangana / Hyderabadi",
            "Coastal Andhra (Krishna / Guntur)",
            "Rayalaseema",
            "Uttarandhra"
        ]
    },
    {
        "code": "ml",
        "name_en": "Malayalam",
        "name_native": "മലയാളം",
        "region": "Kerala & Lakshadweep",
        "dialects": [
            "Central / Kochi Standard",
            "Malabar / Kozhikode",
            "Travancore (Thiruvananthapuram)",
            "Valluvanad"
        ]
    },
    {
        "code": "mr",
        "name_en": "Marathi",
        "name_native": "मराठी",
        "region": "Maharashtra & Goa",
        "dialects": [
            "Puneri Standard",
            "Varhadi (Vidarbha)",
            "Malvani / Konkani-Marathi",
            "Ahirani (Khandesh)"
        ]
    },
    {
        "code": "bn",
        "name_en": "Bengali",
        "name_native": "বাংলা",
        "region": "West Bengal & Tripura",
        "dialects": [
            "Rarh / Kolkata Standard",
            "Varendra",
            "Manbhum",
            "Rajbanshi"
        ]
    },
    {
        "code": "gu",
        "name_en": "Gujarati",
        "name_native": "ગુજરાતી",
        "region": "Gujarat",
        "dialects": [
            "Amdavadi / Standard",
            "Kathiyawadi (Saurashtra)",
            "Surati",
            "Charotari"
        ]
    },
    {
        "code": "pa",
        "name_en": "Punjabi",
        "name_native": "ਪੰਜਾਬੀ",
        "region": "Punjab",
        "dialects": [
            "Majhi (Standard Amritsar)",
            "Doabi",
            "Malwai",
            "Powadhi"
        ]
    },
    {
        "code": "or",
        "name_en": "Odia",
        "name_native": "ଓଡ଼ିଆ",
        "region": "Odisha",
        "dialects": [
            "Mughalbandi / Coastal Cuttack",
            "Sambalpuri / Western",
            "Desiya (Koraput)",
            "Baleswari"
        ]
    },
    {
        "code": "as",
        "name_en": "Assamese",
        "name_native": "অসমীয়া",
        "region": "Assam",
        "dialects": [
            "Eastern Assamese (Standard)",
            "Kamrupi",
            "Goalpariya"
        ]
    },
    {
        "code": "ur",
        "name_en": "Urdu",
        "name_native": "اردو",
        "region": "Pan-India",
        "dialects": [
            "Standard Hindustani",
            "Dakhini (Deccan / Hyderabadi)"
        ]
    },
    {
        "code": "sa",
        "name_en": "Sanskrit",
        "name_native": "संस्कृतम्",
        "region": "Pan-India Classical",
        "dialects": ["Classical Paninian"]
    },
    {
        "code": "kok",
        "name_en": "Konkani",
        "name_native": "कोंकणी",
        "region": "Goa, Coastal Karnataka & Maharashtra",
        "dialects": ["Goan Konkani", "Mangalorean Konkani", "Karwari"]
    },
    {
        "code": "mai",
        "name_en": "Maithili",
        "name_native": "मैथिली",
        "region": "Bihar & Jharkhand",
        "dialects": ["Standard Madhubani", "Angika-influenced"]
    },
    {
        "code": "doi",
        "name_en": "Dogri",
        "name_native": "डोगरी",
        "region": "Jammu & Kashmir",
        "dialects": ["Standard Jammu Dogri"]
    },
    {
        "code": "ks",
        "name_en": "Kashmiri",
        "name_native": "कॉशुर",
        "region": "Kashmir Valley",
        "dialects": ["Maraz", "Kamraz"]
    },
    {
        "code": "sd",
        "name_en": "Sindhi",
        "name_native": "سنڌي",
        "region": "Kutch & Western India",
        "dialects": ["Kutchi-Sindhi", "Vicholi"]
    },
    {
        "code": "sat",
        "name_en": "Santhali",
        "name_native": "ᱥᱟᱱᱛᱟᱲᱤ",
        "region": "Jharkhand, Odisha & West Bengal",
        "dialects": ["Ol Chiki Standard"]
    },
    {
        "code": "brx",
        "name_en": "Bodo",
        "name_native": "बड़ो",
        "region": "Bodoland / Assam",
        "dialects": ["Western Bodo", "Eastern Bodo"]
    },
    {
        "code": "mni",
        "name_en": "Manipuri (Meitei)",
        "name_native": "ꯃꯤꯇꯩꯂꯣꯟ",
        "region": "Manipur",
        "dialects": ["Imphal Valley Standard"]
    },
    {
        "code": "ne",
        "name_en": "Nepali",
        "name_native": "नेपाली",
        "region": "Sikkim & West Bengal",
        "dialects": ["Sikkimese-Nepali", "Darjeeling-Nepali"]
    },
]

class AddSampleRequest(BaseModel):
    base_language: Optional[str] = None
    language: Optional[str] = None
    dialect_name: Optional[str] = None
    dialect: Optional[str] = None
    standard_text: Optional[str] = None
    standard_phrase: Optional[str] = None
    dialect_text: Optional[str] = None
    dialect_phrase: Optional[str] = None
    contributor_name: str = "Anonymous"
    audio_b64: Optional[str] = None

    @model_validator(mode="after")
    def validate_aliases(self):
        self.base_language = self.base_language or self.language or "kn"
        self.dialect_name = self.dialect_name or self.dialect or "Standard"
        self.standard_text = self.standard_text or self.standard_phrase or ""
        self.dialect_text = self.dialect_text or self.dialect_phrase or ""
        if not self.standard_text or not self.dialect_text:
            raise ValueError("Both standard_text and dialect_text are required")
        return self


class TrainModelRequest(BaseModel):
    base_model: str = "AI4Bharat/IndicConformer-v2"
    target_dialect: Optional[str] = None
    dialect: Optional[str] = None
    language: Optional[str] = None
    epochs: int = 5
    learning_rate: float = 0.0002

    @model_validator(mode="after")
    def validate_aliases(self):
        self.target_dialect = self.target_dialect or self.dialect or "Standard"
        return self


class NormalizeDialectRequest(BaseModel):
    text: str
    language: str = "kn"
    dialect: Optional[str] = None


@router.get("/languages")
def get_all_languages():
    return ALL_INDIAN_LANGUAGES


@router.get("/samples")
def get_samples(
    dialect: str = Query("", description="Filter by dialect name"),
    lang: str = Query("", description="Filter by base language code"),
):
    if dialect or lang:
        return trainer_service.get_samples_for_dialect(
            dialect_name=dialect, base_language=lang
        )
    return trainer_service.samples


@router.post("/samples")
def add_dialect_sample(req: AddSampleRequest):
    return trainer_service.add_sample(
        base_language=req.base_language,
        dialect_name=req.dialect_name,
        standard_text=req.standard_text,
        dialect_text=req.dialect_text,
        contributor_name=req.contributor_name,
    )


@router.post("/train")
def train_dialect_model(req: TrainModelRequest):
    job = trainer_service.start_fine_tuning_job(
        base_model=req.base_model,
        target_dialect=req.target_dialect,
        epochs=req.epochs,
    )
    return {
        "status": "success",
        "message": f"LoRA Adapter fine-tuning complete for {req.target_dialect} on {req.base_model}",
        "job": job,
    }


@router.post("/normalize")
def normalize_dialect_text(req: NormalizeDialectRequest):
    return TranslationService.normalize_dialect(
        text=req.text,
        language=req.language,
        dialect=req.dialect,
    )


@router.get("/jobs")
def get_training_jobs():
    return list(trainer_service.jobs.values())


@router.get("/learned")
def get_learned_dialects():
    return trainer_service.storage.get_learned_dialects()
