from .models import StudentTopicPerformance

def update_topic_performance(student, quiz, score, time_taken):
    topic = quiz.module.title if quiz.module else quiz.course.title

    record, _ = StudentTopicPerformance.objects.get_or_create(
        student=student,
        topic=topic
    )

    record.attempts += 1

    if score >= quiz.passing_score:
        record.correct += 1

    record.avg_score = (
        (record.avg_score * (record.attempts - 1)) + score
    ) / record.attempts

    record.avg_time = (
        (record.avg_time * (record.attempts - 1)) + time_taken
    ) / record.attempts

    # 🔥 ADAPTIVE DIFFICULTY (THIS ANSWERS YOUR QUESTION)
    if record.avg_score < 60:
        record.difficulty_level = 'easy'
    elif record.avg_score < 80:
        record.difficulty_level = 'medium'
    else:
        record.difficulty_level = 'hard'

    record.save()



def get_weak_topics(student):
    """
    Returns topics where student performance is weak
    (avg score < 60%)
    """
    return StudentTopicPerformance.objects.filter(
        student=student,
        avg_score__lt=60
    )