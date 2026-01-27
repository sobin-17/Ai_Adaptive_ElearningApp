import pandas as pd
import numpy as np
import pickle
import os
from sklearn.linear_model import LinearRegression, Ridge
from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.metrics import mean_squared_error, r2_score

def train_model():
    """
    Train ML model using real CSV data
    """
    print("="*60)
    print("TRAINING ML MODEL WITH REAL DATA")
    print("="*60)
    
    # Load CSV
    BASE_DIR = os.path.dirname(__file__)
    csv_path = os.path.join(BASE_DIR, "training_data.csv")
    
    if not os.path.exists(csv_path):
        print(f"❌ ERROR: {csv_path} not found!")
        print("Please create training_data.csv with your data")
        return
    
    df = pd.read_csv(csv_path)
    print(f"\n📊 Loaded {len(df)} training samples from CSV")
    print(f"   Columns: {list(df.columns)}")
    
    # Feature Engineering
    print("\n🔧 Engineering features...")
    
    df["normalized_score"] = df["score"] / 100
    
    # Adaptive difficulty based on score
    df["difficulty"] = df["score"].apply(
        lambda x: 0.3 if x < 40 else 0.6 if x < 70 else 1.0
    )
    
    # Completion flag (1 if incomplete, 0 if complete)
    df["is_incomplete"] = df["completed"].apply(lambda x: 0 if x == 1 else 1)
    
    # Normalized time (0-1 range)
    df["normalized_time"] = (df["time_taken"] / 60).clip(0, 1)
    
    # Normalized attempts (0-1 range)
    df["normalized_attempts"] = (df["attempts"] / 5).clip(0, 1)
    
    # Features
    X = df[[
        "normalized_score",
        "difficulty",
        "is_incomplete",
        "normalized_time",
        "normalized_attempts"
    ]].values
    
    # Target: Relevance score
    # Lower score = higher relevance (needs more help)
    # Also consider attempts (more attempts = higher relevance)
    y = (1 - df["normalized_score"]) * (1 + df["normalized_attempts"] * 0.2)
    y = y.clip(0, 1)  # Ensure 0-1 range
    
    print(f"\n📈 Feature matrix shape: {X.shape}")
    print(f"   Target range: {y.min():.2f} - {y.max():.2f}")
    
    # Split data
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42
    )
    
    # Train multiple models and compare
    models = {
        'Linear Regression': LinearRegression(),
        'Ridge Regression': Ridge(alpha=1.0),
        'Random Forest': RandomForestRegressor(n_estimators=50, random_state=42)
    }
    
    best_model = None
    best_score = -float('inf')
    best_name = None
    
    print("\n🤖 Training models...")
    for name, model in models.items():
        model.fit(X_train, y_train)
        
        # Evaluate
        train_score = model.score(X_train, y_train)
        test_score = model.score(X_test, y_test)
        
        # Cross-validation
        cv_scores = cross_val_score(model, X, y, cv=3)
        
        print(f"\n   {name}:")
        print(f"      Train R²: {train_score:.3f}")
        print(f"      Test R²:  {test_score:.3f}")
        print(f"      CV mean:  {cv_scores.mean():.3f} (+/- {cv_scores.std():.3f})")
        
        if test_score > best_score:
            best_score = test_score
            best_model = model
            best_name = name
    
    print(f"\n✅ Best model: {best_name} (Test R² = {best_score:.3f})")
    
    # Test predictions
    print("\n🧪 Test Predictions:")
    test_cases = [
        {
            'features': [0.35, 0.3, 1, 0.4, 0.6],  # Low score, easy, incomplete, high attempts
            'desc': 'Struggling student (35%), easy lesson, incomplete, many attempts'
        },
        {
            'features': [0.75, 1.0, 1, 0.3, 0.2],  # Good score, hard, incomplete, few attempts
            'desc': 'Good student (75%), hard lesson, incomplete'
        },
        {
            'features': [0.90, 0.3, 0, 0.2, 1.0],  # Excellent score, easy, completed
            'desc': 'Excellent student (90%), easy lesson, completed'
        }
    ]
    
    for case in test_cases:
        prediction = best_model.predict([case['features']])[0]
        print(f"   {case['desc']}")
        print(f"      → Relevance: {prediction:.2f}")
    
    # Save best model
    model_path = os.path.join(BASE_DIR, "model.pkl")
    with open(model_path, "wb") as f:
        pickle.dump(best_model, f)
    
    print(f"\n💾 Model saved to: {model_path}")
    print("="*60)
    
    return best_model


if __name__ == "__main__":
    train_model()