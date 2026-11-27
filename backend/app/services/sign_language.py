"""
VOXERA Curated Indian Sign Language (ISL) Phrase Library
Verified phrase animations, step-by-step gesture sequences, multilingual titles,
and emergency/everyday metadata.
"""
from typing import List, Optional
from ..models.schemas import ISLPhrase

CURATED_ISL_LIBRARY: List[ISLPhrase] = [
    ISLPhrase(
        id="isl_hello",
        title_en="Hello / Greetings",
        title_kn="ನಮಸ್ಕಾರ (ಹಲೋ)",
        title_hi="नमस्ते",
        titles={"en": "Hello / Greetings", "kn": "ನಮಸ್ಕಾರ", "hi": "नमस्ते", "ta": "வணக்கம்", "te": "నమస్కారం", "ml": "നമസ്കാരം", "mr": "नमस्कार", "bn": "নমস্কার"},
        category="Greetings",
        description="Standard Indian Sign Language greeting: Flat open palm placed near forehead moving outward in a respectful namaste salute.",
        gesture_steps=["Raise dominant open hand to forehead level", "Move palm outward smoothly with a warm nod", "Optionally join both palms at chest for Namaste"],
        video_url="assets/isl/hello.mp4",
        thumbnail_icon="waving_hand",
        tags=["greeting", "hello", "hi", "namaste", "ನಮಸ್ಕಾರ", "नमस्ते", "வணக்கம்"],
    ),
    ISLPhrase(
        id="isl_thank_you",
        title_en="Thank you",
        title_kn="ಧನ್ಯವಾದಗಳು",
        title_hi="धन्यवाद",
        titles={"en": "Thank you", "kn": "ಧನ್ಯವಾದಗಳು", "hi": "धन्यवाद", "ta": "நன்றி", "te": "ధన్యవాదాలు", "ml": "നന്ദി", "mr": "धन्यवाद", "bn": "ধন্যবাদ"},
        category="Social",
        description="Flat palm starting from the lips or chin moving outward and slightly downward toward the recipient with a slight nod.",
        gesture_steps=["Touch fingertips of flat hand lightly to chin", "Extend hand outward and downward toward listener", "Accompany with a slight head nod"],
        video_url="assets/isl/thank_you.mp4",
        thumbnail_icon="favorite",
        tags=["thanks", "thank you", "gratitude", "ಧನ್ಯವಾದಗಳು", "धन्यवाद", "நன்றி"],
    ),
    ISLPhrase(
        id="isl_need_help",
        title_en="I need help",
        title_kn="ನನಗೆ ಸಹಾಯ ಬೇಕು",
        title_hi="मुझे मदद चाहिए",
        titles={"en": "I need help", "kn": "ನನಗೆ ಸಹಾಯ ಬೇಕು", "hi": "मुझे मदद चाहिए", "ta": "எனக்கு உதவி தேவை", "te": "నాకు సహాయం కావాలి"},
        category="Emergency",
        description="Left open palm faced upward, right closed hand with thumb up placed on the left palm, both hands raised upward toward the chest.",
        gesture_steps=["Hold non-dominant palm flat facing up", "Place dominant closed fist (thumb up) onto flat palm", "Lift both hands upward together toward chest"],
        video_url="assets/isl/need_help.mp4",
        thumbnail_icon="front_hand",
        tags=["help", "assistance", "emergency", "ಸಹಾಯ", "मदद", "உதவி"],
    ),
    ISLPhrase(
        id="isl_need_water",
        title_en="I need water",
        title_kn="ನನಗೆ ನೀರು ಬೇಕು",
        title_hi="मुझे पानी चाहिए",
        titles={"en": "I need water", "kn": "ನನಗೆ ನೀರು ಬೇಕು", "hi": "मुझे पानी चाहिए", "ta": "எனக்கு தண்ணீர் வேண்டும்", "te": "నాకు నీళ్లు కావాలి"},
        category="Basic Needs",
        description="Index and middle finger tapping the side of the chin, followed by open palm pointing inward indicating need for drinking water.",
        gesture_steps=["Form 'W' or cup hand near mouth", "Tilt hand gently toward lips as if drinking", "Point toward self to indicate personal need"],
        video_url="assets/isl/need_water.mp4",
        thumbnail_icon="water_drop",
        tags=["water", "thirst", "drink", "ನೀರು", "पानी", "தண்ணீர்", "నీళ్లు"],
    ),
    ISLPhrase(
        id="isl_hospital",
        title_en="Where is the hospital?",
        title_kn="ಆಸ್ಪತ್ರೆ ಎಲ್ಲಿದೆ?",
        title_hi="अस्पताल कहाँ है?",
        titles={"en": "Where is the hospital?", "kn": "ಆಸ್ಪತ್ರೆ ಎಲ್ಲಿದೆ?", "hi": "अस्पताल कहाँ है?", "ta": "மருத்துவமனை எங்கே உள்ளது?"},
        category="Medical",
        description="Cross sign formed on the upper left arm followed by questioning expression with palms open facing upwards.",
        gesture_steps=["Trace a '+' cross on the upper left arm with two fingers", "Turn both palms upward with raised eyebrows for 'Where?'"],
        video_url="assets/isl/hospital.mp4",
        thumbnail_icon="local_hospital",
        tags=["hospital", "doctor", "medical", "ambulance", "ಆಸ್ಪತ್ರೆ", "अस्पताल"],
    ),
    ISLPhrase(
        id="isl_pain",
        title_en="I am in pain",
        title_kn="ನನಗೆ ನೋವಾಗುತ್ತಿದೆ",
        title_hi="मुझे दर्द हो रहा है",
        titles={"en": "I am in pain", "kn": "ನನಗೆ ನೋವಾಗುತ್ತಿದೆ", "hi": "मुझे दर्द हो रहा है", "ta": "எனக்கு வலிக்கிறது", "te": "నాకు నొప్పిగా ఉంది"},
        category="Medical",
        description="Both index fingers pointed toward each other and twisted in opposing directions near the area of pain.",
        gesture_steps=["Point both index fingers toward each other", "Twist wrists slightly near the affected body area", "Use facial expression to show severity"],
        video_url="assets/isl/pain.mp4",
        thumbnail_icon="healing",
        tags=["pain", "hurt", "ache", "ನೋವು", "दर्द", "வலி", "నొప్పి"],
    ),
    ISLPhrase(
        id="isl_doctor",
        title_en="Please call a doctor",
        title_kn="ದಯವಿಟ್ಟು ವೈದ್ಯರನ್ನು ಕರೆಯಿರಿ",
        title_hi="कृपया डॉक्टर को बुलाएं",
        titles={"en": "Please call a doctor", "kn": "ದಯವಿಟ್ಟು ವೈದ್ಯರನ್ನು ಕರೆಯಿರಿ", "hi": "कृपया डॉक्टर को बुलाएं"},
        category="Medical",
        description="Tap the inner wrist pulse point with index and middle fingers, then beckon with an open hand.",
        gesture_steps=["Tap inner wrist pulse point twice with two fingers", "Make a beckoning motion with open hand"],
        video_url="assets/isl/doctor.mp4",
        thumbnail_icon="medical_services",
        tags=["doctor", "physician", "medical", "ವೈದ್ಯ", "डॉक्टर"],
    ),
    ISLPhrase(
        id="isl_emergency",
        title_en="Emergency!",
        title_kn="ತುರ್ತು ಪರಿಸ್ಥಿತಿ!",
        title_hi="आपातकालीन स्थिति!",
        titles={"en": "Emergency!", "kn": "ತುರ್ತು ಪರಿಸ್ಥಿತಿ!", "hi": "आपातकालीन स्थिति!", "ta": "அவசரநிலை!"},
        category="Emergency",
        description="Rapidly shake both open hands side-to-side above shoulder height with urgent facial expression.",
        gesture_steps=["Raise both hands to shoulder height", "Shake hands briskly side-to-side to signal urgency"],
        video_url="assets/isl/emergency.mp4",
        thumbnail_icon="warning",
        tags=["emergency", "urgent", "danger", "ತುರ್ತು", "आपातकालीन", "அவசரநிலை"],
    ),
    ISLPhrase(
        id="isl_food",
        title_en="I need food",
        title_kn="ನನಗೆ ಊಟ ಬೇಕು",
        title_hi="मुझे खाना चाहिए",
        titles={"en": "I need food", "kn": "ನನಗೆ ಊಟ ಬೇಕು", "hi": "मुझे खाना चाहिए", "ta": "எனக்கு உணவு வேண்டும்"},
        category="Basic Needs",
        description="Bring bunched fingertips to the mouth twice as if eating.",
        gesture_steps=["Bring fingertips together in a gentle pinch", "Tap toward mouth twice to indicate eating"],
        video_url="assets/isl/food.mp4",
        thumbnail_icon="restaurant",
        tags=["food", "eat", "hungry", "meal", "ಊಟ", "खाना", "உணவு"],
    ),
    ISLPhrase(
        id="isl_washroom",
        title_en="Where is the washroom?",
        title_kn="ಶೌಚಾಲಯ ಎಲ್ಲಿದೆ?",
        title_hi="शौचालय कहाँ है?",
        titles={"en": "Where is the washroom?", "kn": "ಶೌಚಾಲಯ ಎಲ್ಲಿದೆ?", "hi": "शौचालय कहाँ है?"},
        category="Basic Needs",
        description="Form 'T' or closed fist with thumb between index/middle finger, shake gently, then sign 'Where?'.",
        gesture_steps=["Hold closed fist with thumb tucked between first two fingers", "Shake gently side-to-side", "Open palms upward for 'Where?'"],
        video_url="assets/isl/washroom.mp4",
        thumbnail_icon="wc",
        tags=["washroom", "toilet", "restroom", "ಶೌಚಾಲಯ", "शौचालय"],
    ),
    ISLPhrase(
        id="isl_yes",
        title_en="Yes",
        title_kn="ಹೌದು",
        title_hi="हाँ",
        titles={"en": "Yes", "kn": "ಹೌದು", "hi": "हाँ", "ta": "ஆம்", "te": "అవును"},
        category="Social",
        description="Closed fist nodding forward at the wrist like a head nod.",
        gesture_steps=["Form a relaxed closed fist", "Nod fist forward at the wrist twice"],
        video_url="assets/isl/yes.mp4",
        thumbnail_icon="check_circle",
        tags=["yes", "agree", "ok", "ಹೌದು", "हाँ", "ஆம்"],
    ),
    ISLPhrase(
        id="isl_no",
        title_en="No",
        title_kn="ಇಲ್ಲ",
        title_hi="नहीं",
        titles={"en": "No", "kn": "ಇಲ್ಲ", "hi": "नहीं", "ta": "இல்லை", "te": "కాదు"},
        category="Social",
        description="Open palm facing outward, waved gently side-to-side with head shake.",
        gesture_steps=["Hold open palm facing forward", "Wave hand side-to-side with a gentle head shake"],
        video_url="assets/isl/no.mp4",
        thumbnail_icon="cancel",
        tags=["no", "not", "disagree", "ಇಲ್ಲ", "नहीं", "இல்லை"],
    ),
    ISLPhrase(
        id="isl_how_much",
        title_en="How much does this cost?",
        title_kn="ಇದರ ಬೆಲೆ ಎಷ್ಟು?",
        title_hi="इसकी कीमत कितनी है?",
        titles={"en": "How much does this cost?", "kn": "ಇದರ ಬೆಲೆ ಎಷ್ಟು?", "hi": "इसकी कीमत कितनी है?"},
        category="Commerce",
        description="Rub thumb across fingertips to sign money/cost, followed by open palms questioning.",
        gesture_steps=["Rub thumb over index and middle fingertips", "Open both hands upward with questioning expression"],
        video_url="assets/isl/how_much.mp4",
        thumbnail_icon="currency_rupee",
        tags=["price", "cost", "money", "upi", "ಬೆಲೆ", "कीमत"],
    ),
    ISLPhrase(
        id="isl_bus_station",
        title_en="Where is the bus station?",
        title_kn="ಬಸ್ ನಿಲ್ದಾಣ ಎಲ್ಲಿದೆ?",
        title_hi="बस अड्डा कहाँ है?",
        titles={"en": "Where is the bus station?", "kn": "ಬಸ್ ನಿಲ್ದಾಣ ಎಲ್ಲಿದೆ?", "hi": "बस अड्डा कहाँ है?"},
        category="Transit",
        description="Mime holding a large steering wheel, then sign 'Where?' with open palms.",
        gesture_steps=["Hold both fists as if gripping a bus steering wheel", "Turn slightly side-to-side", "Open palms upward for 'Where?'"],
        video_url="assets/isl/bus_station.mp4",
        thumbnail_icon="directions_bus",
        tags=["bus", "station", "transit", "travel", "ಬಸ್", "बस"],
    ),
]


class SignLanguageService:
    @staticmethod
    def get_all_phrases() -> List[ISLPhrase]:
        return CURATED_ISL_LIBRARY

    @staticmethod
    def get_phrase_by_id(phrase_id: str) -> Optional[ISLPhrase]:
        for p in CURATED_ISL_LIBRARY:
            if p.id == phrase_id:
                return p
        return None

    @staticmethod
    def search_phrases(query: str) -> List[ISLPhrase]:
        q = query.strip().lower()
        results = []
        for p in CURATED_ISL_LIBRARY:
            if (
                q in p.title_en.lower()
                or q in p.title_kn
                or q in p.title_hi
                or q in p.category.lower()
                or q in p.description.lower()
                or any(q in v.lower() for v in p.titles.values())
                or any(q in tag.lower() for tag in p.tags)
            ):
                results.append(p)
        return results
