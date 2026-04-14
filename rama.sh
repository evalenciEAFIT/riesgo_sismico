#!/bin/bash

# ==============================================================================
#  rama.sh — Script de Sincronización y Despliegue Premium
#  Proyecto: Riesgo Sísmico (Visor Cartográfico)
#  Repositorio: https://github.com/evalenciEAFIT/riesgo_sismico
# ==============================================================================

# Colores Premium
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuración
SOURCE_DIR="/home/edi/PROYECTOS/visor_cartografico_dev_2026"
TARGET_DIR="/home/edi/SISMOS2026EAFIT"
GITHUB_REPO="https://github.com/evalenciEAFIT/riesgo_sismico"
BRANCH="main"

echo -e "${CYAN}🚀 Iniciando proceso de sincronización para: ${YELLOW}riesgo_sismico${NC}"

# 1. Preparar Directorio de Destino
if [ ! -d "$TARGET_DIR" ]; then
    echo -e "${BLUE}▶ Creando directorio de destino...${NC}"
    mkdir -p "$TARGET_DIR"
fi

# 2. Sincronización Inteligente (Excluyendo datos pesados)
echo -e "${BLUE}▶ Sincronizando código fuente (excluyendo datos pesados)...${NC}"
rsync -av --delete \
    --exclude='venv/' \
    --exclude='__pycache__/' \
    --exclude='.git/' \
    --exclude='*.pyc' \
    --exclude='.pytest_cache' \
    --exclude='.env' \
    --exclude='data/*.gpkg' \
    --exclude='data/**/*.gpkg' \
    --exclude='data/*.xlsx' \
    --exclude='data/**/*.xlsx' \
    --exclude='README.pdf' \
    "$SOURCE_DIR/" "$TARGET_DIR/"

# 3. Inicialización/Configuración del Repositorio Git en el destino
cd "$TARGET_DIR" || exit

if [ ! -d ".git" ]; then
    echo -e "${BLUE}▶ Inicializando repositorio Git en destino...${NC}"
    git init -b "$BRANCH"
fi

# Asegurar Remote Correcto
CURRENT_REMOTE=$(git remote get-url origin 2>/dev/null)
if [ "$CURRENT_REMOTE" != "$GITHUB_REPO" ]; then
    echo -e "${YELLOW}ℹ Configurando remote origin a: $GITHUB_REPO${NC}"
    git remote remove origin 2>/dev/null
    git remote add origin "$GITHUB_REPO"
fi

# 4. Crear .gitignore preventivo en el destino (para evitar subidas accidentales)
echo -e "${BLUE}▶ Asegurando .gitignore en destino...${NC}"
cat <<EOF > .gitignore
venv/
__pycache__/
*.pyc
.env
.pytest_cache
*.gpkg
*.xlsx
*.pdf
data/municipios/*/
EOF

# 5. Operaciones de Git
echo -e "${BLUE}▶ Preparando commit...${NC}"
git add .

if git diff --cached --quiet; then
    echo -e "${YELLOW}ℹ Sin cambios pendientes para subir.${NC}"
else
    COMMIT_MSG="Update: $(date '+%Y-%m-%d %H:%M') - Estructura optimizada"
    git commit -m "$COMMIT_MSG"
    echo -e "${GREEN}✓ Cambios comprometidos localmente.${NC}"
fi

# 6. Despliegue a GitHub
echo -e "${BLUE}▶ Sincronizando con GitHub ($BRANCH)...${NC}"
# Intentamos un pull previo para evitar conflictos
git pull origin "$BRANCH" --rebase 2>/dev/null || true

if git push origin "$BRANCH"; then
    echo -e "${GREEN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  ✓ DESPLIEGUE COMPLETADO EN RIESGO_SISMICO                     ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════════════╝${NC}"
else
    echo -e "${RED}✘ Error al subir a GitHub.${NC}"
    echo -e "${YELLOW}💡 Sugerencias:${NC}"
    echo -e "   1. Verifica tu conexión a internet."
    echo -e "   2. Asegúrate de tener permisos en $GITHUB_REPO"
    echo -e "   3. Si es la primera vez, corre: git push -u origin $BRANCH"
    exit 1
fi
