#!/bin/sh

# Start the Ollama service in the background
ollama serve & 

sleep 200

# Pull the deepseek-r1 model
ollama pull deepseek-r1

# Keep the container running
tail -f /dev/null