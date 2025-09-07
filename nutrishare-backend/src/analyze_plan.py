import json
import boto3
import os
from typing import Dict, Any, List
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Initialize clients
bedrock_client = boto3.client('bedrock-runtime', region_name=os.environ.get('AWS_REGION_NAME', 'us-east-1'))
MODEL_ID = os.environ.get('BEDROCK_MODEL_ID', 'us.anthropic.claude-sonnet-4-20250514-v1:0')


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Analyzes recipe/diet plan and returns structured recipes matching iOS app.
    """
    try:
        logger.info("Processing recipe extraction request")
        
        # Parse input
        body = json.loads(event.get('body', '{}'))
        plan_text = body.get('plan', '').strip()
        
        if not plan_text:
            return create_error_response("Missing required field: plan", 400)
        
        if len(plan_text) < 10:
            return create_error_response("Plan text too short, please provide more details", 400)
        
        # Extract recipes
        recipes = extract_recipes(plan_text)
        
        logger.info(f"Successfully extracted {len(recipes)} recipes")
        return create_success_response(recipes)
        
    except json.JSONDecodeError:
        logger.error("Invalid JSON in request body")
        return create_error_response("Invalid JSON in request body", 400)
        
    except Exception as e:
        logger.error(f"Recipe extraction failed: {str(e)}")
        return create_error_response(f"Recipe extraction failed: {str(e)}", 500)


def extract_recipes(plan_text: str) -> List[Dict]:
    """Extract structured recipes from diet plan text."""
    prompt = f"""Extract detailed recipes from the following diet plan text and return them as a JSON array.

Diet Plan:
{plan_text}

For each recipe, provide:
1. name: EXACT recipe name as it appears in the plan text - DO NOT shorten, abbreviate, or modify the title in any way. Use the complete verbatim title from the source text.
2. ingredients: Detailed ingredient list with quantities
3. instructions: Step-by-step cooking/preparation instructions  
4. mealTime: One of: "Morning Cleanser", "Breakfast", "Morning Snack", "Lunch", "Evening Snack", "Dinner"

CRITICAL GUIDELINES:
- Recipe names MUST be exactly as written in the plan - preserve all words, phrases, and descriptors
- Do NOT shorten names (e.g., keep "Grilled Chicken Salad with Mixed Greens" not just "Grilled Chicken Salad")
- Do NOT remove qualifiers or descriptive words from recipe titles
- Be comprehensive: extract ALL meals/recipes mentioned
- Infer reasonable ingredients and instructions if not explicitly provided
- Use proper meal time categories matching the iOS app
- Provide practical, actionable recipes

Return ONLY a JSON array in this exact format:
[
  {{
    "name": "Recipe Name",
    "ingredients": "Detailed ingredient list with quantities",
    "instructions": "Step-by-step instructions",
    "mealTime": "Breakfast"
  }}
]

No additional text or explanation."""

    request_body = {
        "anthropic_version": "bedrock-2023-05-31",
        "max_tokens": 32768,
        "temperature": 0.2,
        "messages": [
            {
                "role": "user",
                "content": [{"type": "text", "text": prompt}]
            }
        ]
    }
    
    response = bedrock_client.invoke_model(
        modelId=MODEL_ID,
        contentType='application/json',
        accept='application/json',
        body=json.dumps(request_body)
    )
    
    response_body = json.loads(response['body'].read())
    content = response_body.get('content', [{}])[0].get('text', '')
    
    # Parse JSON response
    try:
        # Find JSON array bounds
        start_idx = content.find('[')
        end_idx = content.rfind(']') + 1
        
        if start_idx == -1 or end_idx == 0:
            raise ValueError("No JSON array found in response")
        
        json_str = content[start_idx:end_idx]
        recipes_data = json.loads(json_str)
        
        if not isinstance(recipes_data, list):
            raise ValueError("Response is not a JSON array")
        
        # Convert to iOS app format
        recipes = []
        for recipe_data in recipes_data:
            if recipe_data.get('name', '').strip():
                recipe = {
                    "name": recipe_data.get('name', '').strip(),
                    "ingredients": recipe_data.get('ingredients', '').strip(),
                    "instructions": recipe_data.get('instructions', '').strip() or None,
                    "mealTime": recipe_data.get('mealTime', 'Breakfast'),
                    "id": str(len(recipes)),  # Simple ID
                    "createdAt": "2025-09-07T00:00:00Z"  # Current timestamp
                }
                recipes.append(recipe)
        
        return recipes
        
    except (json.JSONDecodeError, ValueError) as e:
        logger.error(f"JSON parsing error: {e}")
        # Return a fallback recipe if parsing fails
        return [{
            "name": "Parsed Plan",
            "ingredients": "See original plan text",
            "instructions": "Follow the original diet plan",
            "mealTime": "Breakfast",
            "id": "0",
            "createdAt": "2025-09-07T00:00:00Z"
        }]


def create_success_response(data: Any) -> Dict[str, Any]:
    """Create successful API Gateway response."""
    return {
        'statusCode': 200,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Headers': 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token',
            'Access-Control-Allow-Methods': 'GET,POST,OPTIONS'
        },
        'body': json.dumps(data)
    }


def create_error_response(message: str, status_code: int = 500) -> Dict[str, Any]:
    """Create error API Gateway response."""
    return {
        'statusCode': status_code,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Headers': 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token',
            'Access-Control-Allow-Methods': 'GET,POST,OPTIONS'
        },
        'body': json.dumps({'error': message})
    }
