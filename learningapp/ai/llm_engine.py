from openai import OpenAI
import os
from django.conf import settings

# Load from environment/settings - NEVER hardcode!
OPENAI_API_KEY = os.getenv("OPENAI_API_KEY") or settings.OPENAI_API_KEY

if not OPENAI_API_KEY:
    raise RuntimeError("❌ API key not found")

# Debug - show only first/last few characters
print(f"✅ Using key: {OPENAI_API_KEY[:15]}...{OPENAI_API_KEY[-6:]}")

client = OpenAI(api_key=OPENAI_API_KEY)


def ask_llm(question, intent="explanation"):
    prompt = f"""
You are an intelligent tutor.
Intent: {intent}
Explain the following question step by step in simple language.

Question: {question}
"""

    try:
        response = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[
                {"role": "system", "content": "You are a helpful tutor."},
                {"role": "user", "content": prompt}
            ],
            temperature=0.7,
            max_tokens=1000
        )
        return response.choices[0].message.content

    except Exception as e:
        print(f"❌ Error: {e}")
        return "I could not generate an answer. Please try again."