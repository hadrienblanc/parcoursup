#!/bin/bash

# Script to decompress CSV files for the Parcoursup algorithms project
# The CSV files are compressed to keep the repository size under GitHub's limits

echo "Décompression des fichiers CSV..."

# Check if gzip is available
if ! command -v gzip &> /dev/null; then
    echo "Error: gzip is not installed. Please install it first."
    exit 1
fi

# Decompress CSV files in ml/ directory
if [ -f "ml/ordre_appels.csv.gz" ]; then
    echo "Décompression de ml/ordre_appels.csv.gz..."
    gzip -dk ml/ordre_appels.csv.gz
    echo "✓ ml/ordre_appels.csv décompressé"
else
    echo "⚠ ml/ordre_appels.csv.gz introuvable"
fi

if [ -f "ml/taux.csv.gz" ]; then
    echo "Décompression de ml/taux.csv.gz..."
    gzip -dk ml/taux.csv.gz
    echo "✓ ml/taux.csv décompressé"
else
    echo "⚠ ml/taux.csv.gz introuvable"
fi

echo ""
echo "Décompression terminée !"
echo "Note: Les fichiers CSV décompressés sont ignorés par git (.gitignore)"