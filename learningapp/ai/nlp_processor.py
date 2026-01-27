import spacy

# Load spaCy model
# Make sure you have run:
# python -m spacy download en_core_web_sm
nlp = spacy.load("en_core_web_sm")


# -------------------------------------------------
# 1. PROCESS QUESTION (KEYWORDS + INTENT)
# -------------------------------------------------
def process_question(text):
    doc = nlp(text)

    # Extract important keywords (nouns, proper nouns, verbs)
    keywords = list(set(
        token.lemma_.lower()
        for token in doc
        if token.pos_ in {"NOUN", "PROPN", "VERB"}
    ))

    # Detect intent
    text_lower = text.lower()
    intent = "explanation"

    if text_lower.startswith("what is") or text_lower.startswith("define"):
        intent = "definition"
    elif "how" in text_lower:
        intent = "how_to"
    elif "why" in text_lower:
        intent = "reasoning"
    elif text_lower.startswith("explain"):
        intent = "explanation"

    return keywords, intent


# -------------------------------------------------
# 2. ANALYZE QUESTION (STRUCTURED OUTPUT)
# -------------------------------------------------
def analyze_question(text):
    keywords, intent = process_question(text)
    return {
        "keywords": keywords,
        "intent": intent
    }


# -------------------------------------------------
# 3. RULE-BASED ANSWER GENERATOR
# -------------------------------------------------
def generate_rule_based_answer(question):
    analysis = analyze_question(question)
    keywords = analysis["keywords"]
    intent = analysis["intent"]

    if not keywords:
        return "Please provide a clearer question with more details."

    topic = ", ".join(keywords[:5])

    if intent == "definition":
        return (
            f"{topic.title()} refers to a concept or term used in this subject. "
            f"It is studied to understand its meaning, purpose, and application."
        )

    elif intent == "how_to":
        return (
            f"To understand how {topic} works, follow these steps:\n"
            f"1. Learn the basic concept of {keywords[0]}.\n"
            f"2. Understand its components and workflow.\n"
            f"3. Apply it using examples or practice.\n"
            f"4. Review the results and improve understanding."
        )

    elif intent == "reasoning":
        return (
            f"{topic.title()} is important because it explains underlying principles. "
            f"It helps improve understanding, decision-making, and problem-solving."
        )

    elif intent == "explanation":
        return (
            f"{topic.title()} can be explained by breaking it into smaller parts. "
            f"Each part contributes to the overall working of the system."
        )

    else:
        return (
            f"This question is related to {topic}. "
            f"Understanding these concepts will help answer it correctly."
        )


# -------------------------------------------------
# 4. MAIN TEST (OPTIONAL)
# -------------------------------------------------
if __name__ == "__main__":
    while True:
        question = input("\nEnter a question (or type 'exit'): ")
        if question.lower() == "exit":
            break

        answer = generate_rule_based_answer(question)
        print("\nAnswer:\n", answer)
