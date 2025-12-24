#!/bin/bash

echo "🔄 Cleaning and rebuilding Flutter app..."
cd /Users/mrmad/Dhruv/final/"dhruvflutter Newwwwwwww"

# Clean and get dependencies
flutter clean
flutter pub get

echo ""
echo "🚀 Starting Flutter app in background..."
flutter run &
PID=$!

echo "⏳ Waiting 15 seconds for app to start and show logs..."
sleep 15

echo ""
echo "📋 === LOGS WITH AUTH FLOW ===" 
echo "Look for these patterns:"
echo "  ✅ [1] through [10] - indicates auth flow progress"
echo "  ❌ Indicates failed validation"
echo "  🔑 Token found"
echo ""

# Let user interrupt
echo "Press Ctrl+C to stop the app..."
wait $PID
