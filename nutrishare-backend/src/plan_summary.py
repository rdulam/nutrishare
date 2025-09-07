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
    Generates plan completion summary based on logged meals matching iOS app.
    """
    try:
        logger.info("Processing plan summary request")
        
        # Parse input
        body = json.loads(event.get('body', '{}'))
        original_plan = body.get('originalPlan', '').strip()
        daily_logs = body.get('dailyLogs', [])
        
        if not original_plan:
            return create_error_response("Missing required field: originalPlan", 400)
        
        if not isinstance(daily_logs, list) or not daily_logs:
            return create_error_response("dailyLogs must be a non-empty array", 400)
        
        if len(original_plan) < 10:
            return create_error_response("Plan text too short, please provide more details", 400)
        
        # Validate daily logs structure
        for i, log_entry in enumerate(daily_logs):
            if not isinstance(log_entry, dict):
                return create_error_response(f"dailyLogs[{i}] must be an object", 400)
            
            required_fields = ['date', 'recipeName', 'mealTime']
            for field in required_fields:
                if field not in log_entry:
                    return create_error_response(f"dailyLogs[{i}] missing required field: {field}", 400)
        
        # Generate summary
        summary_text = generate_summary(original_plan, daily_logs)
        
        logger.info("Successfully generated plan summary")
        return create_success_response(summary_text)
        
    except json.JSONDecodeError:
        logger.error("Invalid JSON in request body")
        return create_error_response("Invalid JSON in request body", 400)
        
    except Exception as e:
        logger.error(f"Summary generation failed: {str(e)}")
        return create_error_response(f"Summary generation failed: {str(e)}", 500)


def generate_summary(original_plan: str, daily_logs: List[Dict]) -> str:
    """Generate plan completion summary."""
    # Format daily logs for the prompt
    logged_meals_text = format_logged_meals(daily_logs)
    
    # Calculate basic analytics
    total_logged = len(daily_logs)
    unique_dates = len(set(log.get('date', '') for log in daily_logs))
    
    prompt = f"""Generate a comprehensive weekly nutrition summary report based on the original diet plan and user's logged meals.

Original Diet Plan:
{original_plan}

User's Logged Meals:
{logged_meals_text}

Analytics:
- Total logged meals: {total_logged}
- Days tracked: {unique_dates}

Please provide a detailed analysis including:
1. Overall adherence assessment
2. Meal timing consistency
3. Pattern analysis (which meals are most/least followed)
4. Nutritional variety and balance
5. Specific achievements and positive highlights
6. Areas for improvement with actionable recommendations
7. Motivational closing remarks

Write in a supportive, encouraging tone. Focus on progress made and provide constructive guidance.
The summary should be comprehensive but easy to read, formatted as plain text with clear sections.

Return only the summary text, no JSON or additional formatting."""

    request_body = {
        "anthropic_version": "bedrock-2023-05-31",
        "max_tokens": 32768,
        "temperature": 0.4,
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
    
    # Clean and format summary
    summary = content.strip()
    
    # Add header if not present
    if not summary.startswith("Weekly Nutrition Summary") and not summary.startswith("Nutrition Summary"):
        header = f"Weekly Nutrition Summary\n{'=' * 30}\n\n"
        summary = header + summary
    
    return summary


def format_logged_meals(daily_logs: List[Dict]) -> str:
    """Format logged meals for prompt inclusion."""
    if not daily_logs:
        return "No meals logged"
    
    # Group by date
    daily_meals = {}
    for entry in daily_logs:
        date = entry.get('date', 'Unknown')
        if date not in daily_meals:
            daily_meals[date] = []
        
        meal_info = f"{entry.get('mealTime', 'Unknown')}: {entry.get('recipeName', 'Unknown')}"
        if entry.get('notes'):
            meal_info += f" (Notes: {entry['notes']})"
        
        daily_meals[date].append(meal_info)
    
    # Format output
    formatted = []
    for date in sorted(daily_meals.keys()):
        formatted.append(f"\n{date}:")
        for meal in daily_meals[date]:
            formatted.append(f"  {meal}")
    
    return "\n".join(formatted)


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
        'body': json.dumps({'result': data})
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
