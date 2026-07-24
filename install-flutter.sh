#!/bin/bash

# 🏁 Script de automatización para instalar Flutter en Vercel
set -e

# Define la versión de Flutter a usar (usamos 'stable' para máxima compatibilidad)
FLUTTER_VERSION="stable"

echo "🚀 Iniciando la instalación automatizada de Flutter SDK..."

# 1. Creamos una carpeta temporal y descargamos el SDK de Flutter
mkdir -p .flutter_sdk
cd .flutter_sdk
echo "📥 Descargando la rama \$FLUTTER_VERSION de Flutter..."
git clone https://github.com/flutter/flutter.git -b \$FLUTTER_VERSION

# 2. Agregamos temporalmente Flutter al PATH para esta sesión de build
export PATH="\$PATH:\`pwd\`/flutter/bin"

# 3. Pre-descargamos las dependencias de desarrollo y activamos el soporte web
echo "🔧 Configurando el motor web de Flutter..."
flutter config --enable-web
flutter precache --web
flutter doctor

# 4. Volvemos a la raíz del proyecto
cd ..

echo "✅ Flutter SDK instalado y configurado correctamente en el PATH temporal."