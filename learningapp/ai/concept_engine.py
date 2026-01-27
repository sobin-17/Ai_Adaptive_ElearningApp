from .models import Concept

from .models import Concept

def get_concept_answer(keywords):
    if not keywords:
        return None

    for word in keywords:
        concept = Concept.objects.filter(
            topic__icontains=word
        ).first()

        if concept:
            return concept

    return None
