# Firebase Project Name Requirements

## ❌ Invalid Characters
Firebase project names **cannot contain underscores (_)**

## ✅ Valid Project Names
Use one of these formats instead:

1. **With hyphen:** `hygiene-hero` ✅
2. **No spaces/hyphens:** `hygienehero` ✅
3. **With spaces:** `Hygiene Hero` ✅
4. **With numbers:** `hygiene-hero-2024` ✅

## Recommended
Use: **`hygiene-hero`** (with hyphen)

This is the most common format and works well for:
- Firebase Console display
- Project URLs
- API references

## After Creating Project
Once you create the project with a valid name, continue with the setup:
1. Add Android app (package name: `com.example.hygiene_hero` - this CAN have underscores)
2. Download `google-services.json`
3. Update `lib/firebase_options.dart` with your config values

**Note:** The Firebase project name and your Android package name are different things:
- **Firebase project name:** `hygiene-hero` (no underscores)
- **Android package name:** `com.example.hygiene_hero` (underscores OK)











