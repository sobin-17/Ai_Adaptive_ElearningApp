def predict_difficulty(avg_score):
    """
    Adaptive difficulty based on performance
    Returns: 'easy', 'medium', or 'hard'
    """
    if avg_score < 40:
        return "easy"
    elif avg_score < 70:
        return "medium"
    return "hard"