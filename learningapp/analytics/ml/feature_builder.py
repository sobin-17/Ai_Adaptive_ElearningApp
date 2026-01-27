def build_features(avg_topic_score, lesson_difficulty, is_completed, avg_time_spent):
    """
    Build ML features for relevance prediction
    
    Args:
        avg_topic_score: Student's average score in topic (0-100)
        lesson_difficulty: 'easy', 'medium', or 'hard'
        is_completed: Boolean, has student completed this lesson?
        avg_time_spent: Average time spent on similar content (minutes)
    
    Returns:
        List of normalized features
    """
    difficulty_map = {
        'easy': 0.3,
        'medium': 0.6,
        'hard': 1.0
    }

    return [
        avg_topic_score / 100,                      # normalized score (0-1)
        difficulty_map.get(lesson_difficulty, 0.5), # difficulty encoding
        0 if is_completed else 1,                   # incomplete bonus
        min(avg_time_spent / 60, 1.0),              # normalized time
    ]
