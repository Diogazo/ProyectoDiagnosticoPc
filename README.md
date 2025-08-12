# 🔧 Sistema Experto de Diagnóstico de PC

Sistema experto en SWI‑Prolog con frontend web. El backend expone endpoints HTTP y sirve `index.html` para evitar CORS.

## 📋 Requisitos Previos

### 1. Instalar SWI-Prolog
- Descarga SWI-Prolog desde: https://www.swi-prolog.org/download/stable
- Instálalo en tu sistema Windows
- Asegúrate de que `swipl` esté disponible en el PATH del sistema

### 2. Verificar la instalación
Abre una terminal y ejecuta:
```bash
swipl --version
```

## 🚀 Cómo usar el sistema

### Paso 1: Iniciar el servidor backend
**Opción A: Archivo batch (Windows, recomendado)**
1. Doble clic en `iniciar_servidor_final.bat`
2. El servidor quedará activo y servirá el frontend en `http://localhost:8080/`

**Opción B: Línea de comandos**
```bash
swipl -s servidor.pl -g "start_server(8080), keep_server_running"
```

### Paso 2: Abrir el frontend
1. Abre `http://localhost:8080/` (lo sirve el propio Prolog)
2. Verás la interfaz del sistema de diagnóstico
3. El estado del servidor se mostrará en la parte superior

### Paso 3: Realizar un diagnóstico
1. Selecciona los síntomas que presenta tu PC
2. Haz clic en "🔍 Diagnosticar Problema"
3. El sistema te dará un diagnóstico basado en los síntomas

## 📦 Estructura del proyecto

- `servidor.pl`: Servidor HTTP en Prolog, base de conocimientos, endpoints y utilidades.
- `index.html`: Frontend web moderno y responsive.
- `iniciar_servidor_final.bat`: Script para iniciar el servidor y mantenerlo activo.
- `README.md`: Este documento.

