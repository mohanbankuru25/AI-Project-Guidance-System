from app.core.config import get_settings

settings = get_settings()

print("Supabase URL:", bool(settings.supabase_url))
print("Publishable key:", bool(settings.supabase_anon_key))
print("Secret key:", bool(settings.supabase_service_role_key))
print("Gemini key:", bool(settings.gemini_api_key))
print("Gemini model:", settings.gemini_model)
print("JWKS URL:", settings.effective_jwks_url)