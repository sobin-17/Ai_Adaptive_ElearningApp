import pickle
import os

MODEL_PATH = os.path.join(os.path.dirname(__file__), "model.pkl")

# Load model
try:
    with open(MODEL_PATH, "rb") as f:
        model = pickle.load(f)
    print("✅ ML model loaded successfully")
except FileNotFoundError:
    print("⚠️ ML model not found. Run train_model.py first!")
    model = None


def predict_relevance(avg_score, completion_rate, avg_time, attempts):
    """
    Predict relevance score for a lesson recommendation
    
    Args:
        avg_score: Student's average score in topic (0-100)
        completion_rate: 0 if not completed, 1 if completed
        avg_time: Average time spent (minutes)
        attempts: Number of quiz attempts in this topic
    
    Returns:
        Relevance score between 0 and 1
    """
    if model is None:
        return simple_relevance_score(avg_score, completion_rate, attempts)
    
    try:
        # Build features (5 features to match training)
        normalized_score = avg_score / 100
        
        # Adaptive difficulty
        if avg_score < 40:
            difficulty = 0.3  # easy
        elif avg_score < 70:
            difficulty = 0.6  # medium
        else:
            difficulty = 1.0  # hard
        
        is_incomplete = 0 if completion_rate > 0 else 1
        normalized_time = min(avg_time / 60, 1.0)
        normalized_attempts = min(attempts / 5, 1.0)
        
        features = [
            normalized_score,
            difficulty,
            is_incomplete,
            normalized_time,
            normalized_attempts
        ]
        
        # Predict
        score = model.predict([features])[0]
        
        # Ensure valid range
        return round(max(0, min(score, 1)), 2)
        
    except Exception as e:
        print(f"⚠️ ML prediction error: {e}")
        return simple_relevance_score(avg_score, completion_rate, attempts)


def simple_relevance_score(avg_score, completion_rate, attempts):
    """
    Fallback: Simple rule-based relevance scoring
    """
    # Base relevance: Lower score = higher relevance
    base_score = 1.0 - (avg_score / 100)
    
    # Boost if not completed
    completion_boost = 0.15 if completion_rate == 0 else 0
    
    # Boost based on attempts (more attempts = needs more help)
    attempt_boost = min(attempts * 0.05, 0.2)
    
    total = base_score + completion_boost + attempt_boost
    
    return round(max(0, min(total, 1)), 2)
