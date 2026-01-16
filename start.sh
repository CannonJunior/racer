#!/bin/bash
# RACER - 3D Aircraft Racing Game
# Start script that ensures clean launch on port 8118

PORT=8118

echo "=========================================="
echo "  RACER - 3D Aircraft Racing Game"
echo "  Starting on port $PORT..."
echo "=========================================="

# Check if a process is running on port 8118
PID=$(lsof -t -i:$PORT 2>/dev/null)

if [ -n "$PID" ]; then
    echo "Found process $PID running on port $PORT"
    echo "Killing process..."
    kill -9 $PID 2>/dev/null
    sleep 1

    # Verify it's killed
    if lsof -t -i:$PORT >/dev/null 2>&1; then
        echo "ERROR: Failed to kill process on port $PORT"
        exit 1
    fi
    echo "Process killed successfully"
else
    echo "Port $PORT is available"
fi

# Change to the script's directory (project root)
cd "$(dirname "$0")"

echo ""
echo "Launching Flutter web application..."
echo "Access the game at: http://localhost:$PORT"
echo ""
echo "Press Ctrl+C to stop the server"
echo "=========================================="

# Run Flutter web server on port 8118
flutter run -d web-server --web-port=$PORT
