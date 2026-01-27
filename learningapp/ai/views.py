from rest_framework.decorators import api_view, permission_classes, authentication_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.authentication import TokenAuthentication

from .nlp_processor import analyze_question, generate_rule_based_answer
from .concept_engine import get_concept_answer


@api_view(['POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def ai_doubt_solver(request):
    question = request.data.get("question")

    if not question:
        return Response({"error": "Question required"}, status=400)

    # 1️⃣ NLP analysis
    analysis = analyze_question(question)

    # 2️⃣ Concept-based answer (highest quality)
    concept = get_concept_answer(analysis["keywords"])

    if concept:
        return Response({
            "answer": concept.explanation,
            "steps": concept.steps,
            "confidence": 0.85,
            "source": "concept_engine"
        })

    # 3️⃣ Rule-based NLP fallback (FREE)
    rule_answer = generate_rule_based_answer(question)

    return Response({
        "answer": rule_answer,
        "steps": [],
        "confidence": 0.65,
        "source": "rule_based_nlp"
    })
