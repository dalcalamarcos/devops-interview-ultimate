# DevOps Interview — Prueba Técnica (Craftech)

> **Importante:** la prueba técnica completa debe ser entregada en un único repositorio.
>
> El enunciado original de cada prueba se encuentra en [`prueba-tecnica.pdf`](prueba-tecnica.pdf).

## Índice

- [Estructura del repositorio](#estructura-del-repositorio)
- [Requisitos previos](#requisitos-previos)
- [Cumplimiento de la consigna](#cumplimiento-de-la-consigna)
- [Prueba 1 — Diagrama de red](#prueba-1--diagrama-de-red)
- [Prueba 2 — Deployment Django + React](#prueba-2--deployment-django--react)
- [Prueba 3 — CI/CD con nginx](#prueba-3--cicd-con-nginx)
- [Uso de IA](#uso-de-ia)

## Estructura del repositorio

```
.
├── prueba-1/            # Diagrama de red y costos
├── prueba-2/            # Django + React dockerizados
│   ├── backend/         # API Django + Dockerfile
│   ├── frontend/        # SPA React + Dockerfile + nginx.conf
│   ├── k8s/             # Desafío: manifests y scripts para kind
│   ├── docker-compose.yml
│   └── .env.example
├── prueba-3/            # nginx + CI/CD
│   ├── index.html       # Página por defecto de nginx + versión
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── deploy.sh        # Deploy con healthcheck y rollback
├── .github/workflows/
│   └── prueba-3.yml     # Pipeline de la prueba 3
└── prueba-tecnica.pdf   # Enunciado
```

## Requisitos previos

Probado en macOS 26 (Apple Silicon, arm64). Las imágenes no dependen de la arquitectura: también se construyen en amd64.

| Herramienta | Versión probada | Para |
|---|---|---|
| Docker + Docker Compose v2 | 28.3 / 2.38 | Prueba 2 |
| kind | 0.33.0 | Prueba 2 (desafío) |
| kubectl | 1.32 | Prueba 2 (desafío) |
| openssl | cualquiera | Generar secretos locales |
| actionlint | 1.7.12 | Prueba 3 (validar el workflow) |

## Cumplimiento de la consigna

Cada punto del [enunciado](prueba-tecnica.pdf), desafíos incluidos (requeridos para Semi Senior).

| Prueba | Requisito | Estado | Dónde |
|---|---|---|---|
| 1 | Diagrama de red en AWS | ✅ | [`arquitectura.png`](prueba-1/arquitectura.png) · [`.drawio`](prueba-1/arquitectura.drawio) |
| 1 | Cargas variables, HA, frontend JS, base relacional y no relacional, 2 microservicios externos, soluciones distribuidas | ✅ | [`descripcion.md`](prueba-1/descripcion.md#cómo-se-cumple-cada-requisito) |
| 1 | Descripción de media a una página: decisiones, porqué de cada servicio y cómo se cumple cada requisito | ✅ | [`descripcion.md`](prueba-1/descripcion.md) |
| 1 | Desafío: desglose por servicio, con la calculadora de AWS | ✅ | [`costos.md`](prueba-1/costos.md#desglose-mensual) · [estimación en la calculadora](https://calculator.aws/#/estimate?id=be699a4633f18481754f24b61e9e881f22f611cf): 733 USD/mes. [Contraste](prueba-1/costos.md#contraste-con-la-calculadora) con la estimación propia (734 USD). |
| 1 | Desafío: justificación de los parámetros | ✅ | [`costos.md`](prueba-1/costos.md#supuestos) |
| 1 | Desafío: trade-offs con presupuesto −30% y tráfico ×2 | ✅ | [`costos.md`](prueba-1/costos.md#trade-offs) |
| 2 | Dockerfile del backend y del frontend | ✅ | [`backend/Dockerfile`](prueba-2/backend/Dockerfile) · [`frontend/Dockerfile`](prueba-2/frontend/Dockerfile) |
| 2 | Un único `docker-compose.yml` en la raíz de `prueba-2/` | ✅ | [`docker-compose.yml`](prueba-2/docker-compose.yml) |
| 2 | Instrucciones para compilar y levantar en local | ✅ | [Cómo compilar y levantar en local](#cómo-compilar-y-levantar-en-local) |
| 2 | Instrucciones para desplegar en la nube | ✅ | [Cómo desplegar en la nube](#cómo-desplegar-en-la-nube) (documentado, no ejecutado) |
| 2 | Justificación (supervisor, scripts, compose, Kubernetes) | ✅ | [Decisiones](#decisiones) |
| 2 | Desafío: Deployment, Service e Ingress por servicio | ✅ | [`prueba-2/k8s/app/`](prueba-2/k8s/app). Postgres no tiene Ingress porque no se expone. |
| 2 | Desafío: levantar el cluster sin pasos manuales | ✅ | [`up.sh`](prueba-2/k8s/up.sh), un solo comando |
| 2 | Desafío: porqué de la estructura y manejo de variables y secretos en un ambiente real | ✅ | [Desafío: Kubernetes local con kind](#desafío-kubernetes-local-con-kind) |
| 3 | Dockerfile de nginx con su `index.html` | ✅ | [`prueba-3/Dockerfile`](prueba-3/Dockerfile) |
| 3 | Pipeline que se dispara al cambiar el `index.html`, construye la imagen y actualiza el servicio | ✅ | [`prueba-3.yml`](.github/workflows/prueba-3.yml). [Corrido en GitHub](https://github.com/dalcalamarcos/devops-interview-ultimate/actions): push a `main` → staging y tag → production. |
| 3 | Explicación del pipeline, cómo replicarlo y justificación | ✅ | [Pipeline](#pipeline) · [Cómo replicar el entorno](#cómo-replicar-el-entorno) · [Justificación](#justificación-de-herramientas-y-plataforma) |
| 3 | Desafío: staging en `main`, production por tag, un contenedor por ambiente | ✅ | [Desafío: ambientes, versionado y rollback](#desafío-ambientes-versionado-y-rollback) |
| 3 | Desafío: tag único por build, sin `latest` | ✅ | Ídem |
| 3 | Desafío: rollback | ✅ ⚠️ | Manual por `workflow_dispatch`, probado en GitHub ([#5](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51424834888)). El automático por healthcheck se probó solo en local; **en GitHub no se probó**. |
| — | Uso de IA: prompts, herramientas, MCPs y conceptos | ✅ | [Uso de IA](#uso-de-ia) |

## Prueba 1 — Diagrama de red

### Entregables

- Diagrama: [`arquitectura.png`](prueba-1/arquitectura.png) (editable en [`arquitectura.drawio`](prueba-1/arquitectura.drawio), con draw.io).
- Descripción, decisiones y cumplimiento de cada requisito: [`descripcion.md`](prueba-1/descripcion.md).
- Estimación de costos y trade-offs: [`costos.md`](prueba-1/costos.md).

![Diagrama de red](prueba-1/arquitectura.png)

### Resumen de la arquitectura

AWS en `us-east-1`, con 2 zonas de disponibilidad y subnets públicas, privadas de aplicación y privadas de datos. CloudFront es la única entrada: sirve el frontend React desde S3 y enruta `/api/*` a un ALB, con WAF delante y Route 53 para el DNS. El backend corre en ECS Fargate con autoscaling entre 2 y 8 tasks. Los datos van en Aurora PostgreSQL (writer más una réplica en la otra AZ) y en DynamoDB on-demand, a la que se accede por un gateway endpoint. Los dos microservicios externos se consumen por un NAT Gateway en cada AZ, con timeouts, reintentos y circuit breaker.

### Alternativas descartadas

- **3 AZ:** más resiliencia, pero suma un NAT y más tasks mínimas. Con 2 AZ se cubre la caída de una zona, y el almacenamiento de datos ya usa 3.
- **ALB público con CORS:** obliga a tener dos dominios, dos puntos de WAF y a exponer el ALB a internet.
- **Interface endpoints (ECR, Logs, Secrets Manager):** sacarían ese tráfico del NAT, pero cuestan unos USD 7 por mes por endpoint y AZ. Los sumaría si el volumen de pulls y logs lo justifica.

### Desafío: estimación de costos

Unos **734 USD/mes** para 30 M de requests de API y 500 GB de salida por mes. Aurora representa el 58%. Con un presupuesto 30% menor, el costo baja a unos 495 USD/mes con una instancia reservada para el writer, la réplica en `t4g.medium` y un solo NAT, a cambio de perder capacidad tras un failover y la salida redundante. Con el tráfico duplicado sube a unos 975 USD/mes (+33%), porque la mayor parte del costo es fija. La [estimación en la calculadora de AWS](https://calculator.aws/#/estimate?id=be699a4633f18481754f24b61e9e881f22f611cf) da **733 USD/mes**, contra 734 de la estimación propia hecha con la AWS Price List API; las diferencias están en [`costos.md`](prueba-1/costos.md#contraste-con-la-calculadora).

## Prueba 2 — Deployment Django + React

Cuatro servicios en un único [`docker-compose.yml`](prueba-2/docker-compose.yml):

| Servicio | Qué hace |
|---|---|
| `db` | PostgreSQL 17 con volumen persistente. No publica puertos. |
| `migrate` | Corre las migraciones (y el fixture de ejemplo si `LOAD_FIXTURES=1`) y termina. |
| `backend` | Django con Gunicorn. Arranca cuando la base está healthy y `migrate` terminó bien. |
| `frontend` | nginx sirve el build de React y hace proxy de `/api/` al backend. Es el único puerto publicado. |

### Cómo compilar y levantar en local

1. Crear el `.env` (ignorado por git) con secretos generados en el momento:

```bash
cd prueba-2
cp .env.example .env
sed -i.bak "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/; s/^SECRET_KEY=.*/SECRET_KEY=$(openssl rand -hex 32)/" .env && rm .env.bak
```

2. Construir y levantar. `--wait` vuelve cuando todos los servicios están healthy:

```bash
docker compose up -d --build --wait
```

3. Abrir http://localhost:8080, registrar un usuario en **Sign UP** e ingresar con él. La API queda en http://localhost:8080/api/ (por ejemplo, `/api/health`).

4. Correr los tests del backend:

```bash
docker compose run --rm --no-deps backend pytest -p no:cacheprovider
```

5. Bajar el stack. Los datos se conservan en el volumen `postgres_data`; para borrarlos, agregar `-v`:

```bash
docker compose down
```

### Cómo desplegar en la nube

El destino es la arquitectura de la [prueba 1](#prueba-1--diagrama-de-red):
- backend en ECS Fargate detrás del ALB;
- frontend estático en S3 + CloudFront, que enruta `/api/*` al ALB (por eso la app usa `/api/` relativo);
- Aurora PostgreSQL, con las credenciales en Secrets Manager.

> **Estos comandos no se ejecutaron:** la prueba no crea recursos en la nube. Además, dan por creada la infraestructura de la prueba 1 (VPC, ALB, Aurora, cluster ECS, bucket y distribución), que en un proyecto real se crea con Terraform.

```bash
export AWS_REGION=us-east-1 ACCOUNT_ID=<cuenta> VERSION=$(git rev-parse --short HEAD)
export REGISTRY=$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# 1. Secretos de la app (la contraseña de Aurora la gestiona RDS en Secrets Manager)
aws secretsmanager create-secret --name craftech/backend \
  --secret-string "{\"SECRET_KEY\":\"$(openssl rand -hex 32)\"}"

# 2. Imagen del backend en ECR (arm64 para Fargate Graviton)
aws ecr create-repository --repository-name craftech/backend
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRY"
docker buildx build --platform linux/arm64 --provenance=false \
  -t "$REGISTRY/craftech/backend:$VERSION" --push prueba-2/backend

# 3. Nueva revisión de la task definition (ver los campos más abajo)
aws ecs register-task-definition --cli-input-json file://taskdef-backend.json

# 4. Migraciones: una tarea única con la misma imagen, antes de actualizar el servicio
aws ecs run-task --cluster craftech --launch-type FARGATE --task-definition craftech-backend \
  --network-configuration "awsvpcConfiguration={subnets=[<subnets-app>],securityGroups=[<sg-backend>]}" \
  --overrides '{"containerOverrides":[{"name":"backend","command":["python","manage.py","migrate","--noinput"]}]}'
aws ecs wait tasks-stopped --cluster craftech --tasks <task-arn>   # y verificar exitCode 0

# 5. Rolling update del backend
aws ecs update-service --cluster craftech --service backend --task-definition craftech-backend
aws ecs wait services-stable --cluster craftech --services backend

# 6. Frontend: extraer el build de la etapa "build" del Dockerfile, subirlo a S3 e invalidar index.html
docker build --target build -t craftech/frontend-build prueba-2/frontend
docker create --name fe craftech/frontend-build && docker cp fe:/app/build ./build && docker rm fe
aws s3 sync ./build "s3://<bucket-frontend>" --delete
aws cloudfront create-invalidation --distribution-id <id> --paths "/index.html"
```

Campos clave de `taskdef-backend.json`:
- imagen `$REGISTRY/craftech/backend:$VERSION`, con `runtimePlatform` ARM64;
- puerto 8000 y healthcheck a `/api/health`;
- `environment`: `DEBUG=0`, `LOAD_FIXTURES=0`, `DJANGO_ALLOWED_HOSTS` con el dominio, y `SQL_HOST`, `SQL_DATABASE` y `SQL_USER` del cluster Aurora;
- `secrets`: `SECRET_KEY` y `SQL_PASSWORD` desde Secrets Manager;
- logs a CloudWatch (`awslogs`).

En un pipeline real, los pasos 2 a 6 los ejecuta CI/CD con un rol OIDC, no una persona.

### Decisiones

- **Un proceso por contenedor, orquestado por Compose o Kubernetes, sin supervisor.** El orquestador ya reinicia, chequea la salud, junta los logs y escala cada servicio por separado. Supervisor dentro de un contenedor le oculta las fallas al orquestador: el contenedor sigue "vivo" aunque un proceso muera. También mezcla los logs y obliga a escalar backend y frontend juntos.
- **Gunicorn en lugar de `runserver`.** `runserver` es el servidor de desarrollo de Django: no es seguro ni eficiente en producción.
- **nginx sirve el frontend y hace proxy de `/api/`.** El navegador ve un solo origen: no hace falta CORS y la misma imagen sirve en cualquier ambiente, porque la URL de la API no queda fija en el build.
- **Migraciones en un servicio aparte que corre una vez.** El script original hacía `flush` (borraba los datos) en cada arranque. Separadas, varias réplicas del backend no compiten migrando al mismo tiempo, y en la nube el mismo comando corre como tarea única.
- **Fixture de ejemplo controlado por `LOAD_FIXTURES`:** activo en local y en kind, apagado en la nube. Ver [limitaciones](#limitaciones-conocidas).
- **Healthchecks y `depends_on` por condición:** cada servicio arranca cuando su dependencia está lista, no solo creada. El healthcheck del backend usa `/api/health` y no consulta la base, para que una caída de Postgres no reinicie el backend en cascada.
- **nginx resuelve `backend` solo al arrancar.** Con `depends_on: {restart: true}`, Compose reinicia el frontend cada vez que reinicia o recrea el backend, así no queda apuntando a una IP vieja.
- **Imágenes multi-stage, usuario no root y versiones fijas.**
  - Backend: `psycopg2` se compila en una etapa con `gcc` y la imagen final solo lleva `libpq5` (329 MB).
  - Frontend: Node solo construye; la imagen final es `nginx-unprivileged` (97 MB, puerto 8080, sin source maps).
  - `.dockerignore` en ambos, para no copiar `.env`, `node_modules` ni cachés.
- **Configuración por variables de entorno** (`settings.py` ya las leía). Los secretos salen de un `.env` generado localmente e ignorado por git. Se eliminó `.env.postgres`, que tenía credenciales versionadas.
- **Versiones fuera de soporte, documentadas como deuda de seguridad.** Django 4.0.1 (sin soporte desde abril de 2023) solo funciona hasta Python 3.10 (sin soporte desde octubre de 2026). Actualizar implica pasar a Django 5.2 LTS y subir DRF y django-cors-headers, un cambio de la app que excede la consigna. Es lo primero que haría antes de producción.

### Cambios al código de la aplicación

| Archivo | Cambio | Por qué |
|---|---|---|
| `frontend/src/config/constant.js` | `API_SERVER` pasa de `http://localhost:8000/api/` a `/api/` | Mismo origen detrás de nginx, el Ingress o CloudFront. |
| `backend/core/urls.py` | Agrega `GET /api/health` | Healthcheck y probes. |
| `backend/requirements.txt` | Agrega `gunicorn` | Servidor WSGI de producción. |
| `backend/entrypoint.sh` | Eliminado | Hacía `flush` en cada arranque, corría `makemigrations` sobre una app inexistente y `runserver`. |
| `backend/docker-compose.yml`, `backend/.env.postgres` | Eliminados | La consigna pide un único compose; las credenciales no van en el repo. |
| `backend/README.md`, `frontend/README.md` | Actualizado el arranque con Docker y la URL de la API | Describían el compose y la URL anteriores. |

### Desafío: Kubernetes local con kind

Un solo comando crea el cluster, construye las imágenes y despliega todo. Se puede volver a ejecutar:

```bash
prueba-2/k8s/up.sh
```

La app queda en http://localhost:8081, con los mismos pasos de registro y login. Para inspeccionarla y para borrar todo:

```bash
export KUBECONFIG=$PWD/prueba-2/k8s/.kubeconfig
kubectl --context kind-craftech -n craftech get pods,ingress
prueba-2/k8s/down.sh
```

`up.sh`:
1. Crea el cluster `craftech` si no existe. Usa un kubeconfig propio (`k8s/.kubeconfig`), así no modifica `~/.kube/config` ni el contexto actual de quien lo corre.
2. Construye las imágenes y las etiqueta con su ID de contenido. Si el código cambia, el tag cambia y los pods se actualizan; si no cambia, no hay rollout. Después las carga en el nodo con `kind load`.
3. Genera la contraseña de Postgres y la `SECRET_KEY` solo la primera vez, en `k8s/app/.secrets/` (ignorado por git). No las regenera, porque la contraseña tiene que seguir coincidiendo con el volumen.
4. Instala Traefik, aplica los manifests con kustomize, recrea el Job de migraciones y espera a que terminen el Job y los rollouts.

```
k8s/
├── kind-config.yaml       # nodo 1.34 fijado por digest; puerto 80 del nodo → localhost:8081
├── up.sh / down.sh
├── traefik/traefik.yaml   # controller de Ingress: RBAC, Deployment, IngressClass
└── app/                   # kustomize (kubectl apply -k)
    ├── kustomization.yaml # namespace, generadores de ConfigMap y Secret
    ├── config.env         # configuración no sensible
    ├── postgres/          # StatefulSet con PVC + Service headless
    ├── backend/           # Deployment, Service, Ingress (/api) y Job de migraciones
    └── frontend/          # Deployment, Service, Ingress (/)
```

**Por qué esta estructura.**
- **Kustomize** viene con kubectl: no hace falta Helm, que la consigna no pide.
- **Una carpeta por servicio y un archivo por recurso:** cada pieza se encuentra y se revisa sola.
- **Los generadores agregan un hash al nombre del ConfigMap y del Secret:** si cambia un valor, los pods se recrean solos.
- **Los tags de imagen se fijan en un overlay** que genera `up.sh` (`k8s/.build/`). La base queda genérica, igual que con overlays por ambiente.
- **Traefik va aparte** porque es infraestructura del cluster, no de la app.
- **La base no tiene Ingress:** solo la usa el backend dentro del cluster.
- **Detalles de los Deployments:**
  - el backend tiene un initContainer que espera con `migrate --check` a que el Job aplique las migraciones;
  - todos los pods tienen probes, requests/limits y corren sin root ni capabilities;
  - los probes del backend mandan `Host: localhost`, porque kubelet usa la IP del pod y Django la rechazaría por `ALLOWED_HOSTS`.

**Por qué Traefik.** ingress-nginx se retiró en marzo de 2026 y ya no recibe parches de seguridad. Traefik está mantenido, implementa el recurso `Ingress` estándar que pide la consigna (y Gateway API, para migrar más adelante) y se instala con un manifest corto, sin CRDs ni Helm.

**Variables y secretos en un ambiente real.**
- La configuración no sensible va en ConfigMaps, con un overlay de kustomize por ambiente (dev, staging, prod).
- Los secretos no se versionan ni se generan a mano. Viven en AWS Secrets Manager y los sincroniza External Secrets Operator, con acceso por IAM (EKS Pod Identity).
- Para GitOps puro, la alternativa es SOPS o Sealed Secrets (cifrados en el repo).
- La rotación de un secreto dispara un rollout gracias al hash del nombre.
- La base sería Aurora administrada, no un StatefulSet en el cluster.

**Versión de Kubernetes.** kind 0.33 publica nodos 1.34 a 1.37; uso 1.34.11, la más cercana al kubectl 1.32 con el que se probó. Esa combinación excede el skew de ±1 que soporta kubectl (avisa con un warning), pero funcionó para todo lo usado. Con un kubectl 1.33 o más nuevo no hay aviso.

### Verificación realizada

- **Compose:**
  - build desde cero (`--no-cache`) y los 4 tests del backend en el contenedor;
  - registro (201) y login (200) desde el navegador, a través de nginx;
  - el login sigue funcionando después de `docker compose down` y `up`;
  - `docker compose restart backend` reinicia el frontend.
- **kind:**
  - `up.sh` desde cero en unos 2 minutos, y los 4 tests dentro del pod;
  - registro (con curl) y login (con curl y desde el navegador) por el Ingress;
  - los datos siguen ahí después de recrear `postgres-0` y los pods del backend;
  - una segunda corrida de `up.sh` no reinicia ningún pod;
  - con un cambio en el código, los Deployments pasan a la imagen nueva;
  - `~/.kube/config` no cambió (mismo checksum y contexto).

### Limitaciones conocidas

- **Versiones fuera de soporte:** Django 4.0.1 y Python 3.10 (ver [decisiones](#decisiones)).
- **El fixture pisa al usuario con pk=1 en cada migración** cuando `LOAD_FIXTURES=1`. Ese usuario se llama `admin` pero no es superusuario (el fixture no define `is_superuser` ni `is_staff`) y su contraseña no está documentada.
- **Login con 500 al cambiar `SECRET_KEY`.** `login.py` solo captura `ExpiredSignatureError`: si cambia la clave y hay sesiones guardadas, el JWT viejo falla con otra excepción y el login devuelve 500. Lo comprobé en compose. No lo corregí, para no tocar la lógica de la app; por eso `up.sh` no regenera la clave.
- **Recrear el backend con `docker compose up --no-deps`** no reinicia el frontend: en ese caso hay que reiniciarlo a mano.
- **El Job de migraciones puede reintentar** algunas veces mientras Postgres arranca (`restartPolicy: OnFailure`). Es esperado.
- **Tocar un archivo sin cambiarlo** (por ejemplo, con `git checkout`) también cambia el tag de la imagen, porque la fecha de modificación entra en la capa, y provoca un rollout innecesario.
- **Borrar el cluster** con `down.sh` borra también los datos.

## Prueba 3 — CI/CD con nginx

nginx (`nginx-unprivileged`, sin root, puerto 8080) sirve el [`index.html`](prueba-3/index.html) por defecto de la imagen oficial. El único cambio es la versión en el título y el encabezado (`Welcome to nginx! - v1.1.0`), para ver qué versión sirve cada ambiente. El pipeline está en [`.github/workflows/prueba-3.yml`](.github/workflows/prueba-3.yml), porque GitHub solo lee workflows desde la raíz del repo. El deploy lo hace [`prueba-3/deploy.sh`](prueba-3/deploy.sh).

> **Importante:** el deploy corre sobre el Docker del propio runner de GitHub. **Los contenedores terminan con el job: no hay un servicio permanente.** Lo que persiste entre corridas es el estado de cada ambiente, guardado como tags puntero en GHCR. Más abajo se explica por qué, y cómo se llevaría a una VM sin cambiar `deploy.sh`.

### Pipeline

```
push a main que toca prueba-3/ o el workflow
  └─ build ─► ¿existe sha-<src>? sí: no se reconstruye │ no: buildx amd64+arm64 ─► push sha-<src>
      └─ deploy (staging) ─► levanta la versión vigente ─► deploy.sh ─► healthcheck
           ├─ OK    ─► puntero "staging" ─► marca staging-ok-<digest>
           └─ falla ─► rollback a la vigente ─► job en rojo, el puntero no se mueve

push de un tag vX.Y.Z
  └─ promote ─► exige sha-<src> y staging-ok-<digest> ─► tag vX.Y.Z sobre el mismo digest (sin rebuild)
      └─ deploy (production) ─► igual que staging ─► puntero "production"

workflow_dispatch (ambiente, versión)
  └─ select ─► valida la versión (production: solo vX.Y.Z) ─► deploy (ambiente elegido)
```

- **`<src>` es el último commit que modificó `prueba-3/`.** Si un push solo cambia el workflow, `<src>` es el mismo y la imagen ya existe: no se reconstruye ni se vuelve a publicar, así los tags `sha-*` son inmutables. Los jobs que calculan `<src>` hacen checkout con historial completo (`fetch-depth: 0`).
- **El filtro `paths` no se evalúa en push de tags**, así que un tag siempre dispara el workflow, aunque el commit no haya tocado `prueba-3/`. La promoción usa el `<src>` del commit etiquetado.
- **`deploy.sh <ambiente> <imagen>`:**
  1. anota qué imagen corre en ese momento;
  2. levanta la nueva con `docker compose up --wait`, que espera al healthcheck;
  3. si falla, vuelve a la anterior y termina con error.

  En el primer deploy de un ambiente no hay anterior: baja el contenedor roto y termina con `Primer deploy fallido: no hay versión anterior a la cual volver`.
- **Permisos y seguridad:**
  - `GITHUB_TOKEN` queda en `contents: read` a nivel workflow, y cada job declara `packages: write` o `read` según lo que necesita;
  - los inputs de `workflow_dispatch` llegan al script como variables de entorno, nunca interpolados con `${{ }}`;
  - las actions están fijadas por SHA, con la versión en un comentario.
- **Concurrencia.** El grupo es `deploy-<ambiente>`, sin `cancel-in-progress`, para que nunca se corte un deploy a la mitad. Según la [documentación de GitHub](https://docs.github.com/en/actions/writing-workflows/choosing-what-your-workflow-does/control-the-concurrency-of-workflows-and-jobs), por defecto hay como máximo una corrida en curso y **una sola pendiente** por grupo: si llega otra, la pendiente se cancela y la reemplaza la nueva.
  - **En production:** si se pushean `v1.1.0` y `v1.2.0` mientras `v1.0.0` se está desplegando, `v1.1.0` se cancela y nunca llega a production; queda `v1.2.0`. Lo mismo pasa con un rollback manual pendiente si después llega un tag.
  - Es aceptable porque gana el último pedido, pero hay que mirar qué corridas quedaron canceladas.
  - GitHub ya ofrece `concurrency.queue: max`, que encola hasta 100 corridas sin saltear ninguna, pero actionlint 1.7.12 todavía no lo reconoce. Lo dejé con el comportamiento por defecto.

### Cómo replicar el entorno

**En GitHub:**

1. Hacer fork del repositorio. **En un fork, Actions viene desactivado:** hay que habilitarlo en la pestaña *Actions*. No hace falta configurar secretos: el workflow usa `GITHUB_TOKEN` para GHCR.
2. *(Opcional)* En *Settings → Environments*, crear `production` con *Required reviewers*, para que cada deploy a production espere una aprobación manual. Es configuración del repo, no del código.
3. Modificar `prueba-3/index.html` (por ejemplo, la versión del título) y pushear a `main`: corre el build y el deploy a staging. En la prueba, **el primer push del repo nuevo no disparó el workflow**; lo disparó el primer commit que cambió `index.html`.
4. **Esperar a que el deploy a staging termine bien** y recién entonces crear el tag. Si el tag llega antes, la promoción falla porque todavía no existe `staging-ok-<digest>`; en ese caso hay que borrar el tag y volver a pushearlo.

```bash
git tag v1.0.0
git push origin v1.0.0
```

5. Rollback manual: *Actions → prueba-3 (nginx) → Run workflow*, eligiendo el ambiente y la versión: `vX.Y.Z`, o `sha-<12 caracteres>` solo para staging.

La imagen queda en `ghcr.io/<owner>/craftech-nginx`. En una cuenta personal, GHCR crea el paquete como privado; el workflow lo usa con su token igual.

**En local** (la misma lógica de deploy, sin GitHub):

```bash
docker build -t craftech-nginx:v1 prueba-3
prueba-3/deploy.sh staging craftech-nginx:v1      # http://localhost:8082
prueba-3/deploy.sh production craftech-nginx:v1   # http://localhost:8083
docker compose -p craftech-staging down      # limpiar: contenedor y red
docker compose -p craftech-production down
```

**En una VM** (documentado, no ejecutado). El mismo `deploy.sh` funciona contra un Docker remoto por SSH:

```bash
export DOCKER_HOST=ssh://deploy@<vm>          # usuario del grupo docker, sin sudo
echo "$GHCR_TOKEN" | docker login ghcr.io -u <usuario> --password-stdin
prueba-3/deploy.sh production ghcr.io/<owner>/craftech-nginx:v1.0.0
```

En el workflow se reemplazaría el paso "Levantar la versión vigente", que no hace falta porque la VM conserva el contenedor anterior, por cargar la clave SSH (un secret del environment) y fijar el `known_hosts` de la VM.

### Justificación de herramientas y plataforma

- **GitHub Actions:** el repo ya vive en GitHub y no hace falta otra cuenta ni otro servicio. Tiene environments, concurrencia y `GITHUB_TOKEN` con permisos por job.
- **GHCR:** usa la misma identidad que el repo y se autentica con `GITHUB_TOKEN`, sin secretos extra. Permite retaguear una imagen sin bajarla (`buildx imagetools create`), que es lo que hace posible promover sin rebuild.
- **Docker Compose como plataforma:** es la misma herramienta de la prueba 2. Para un nginx sin estado, Swarm o Kubernetes agregarían complejidad sin cambiar nada de lo que se evalúa: ambientes, versionado y rollback.
- **Deploy efímero en el runner, con el estado en el registro:**

| | VM propia por SSH | Efímero en el runner (elegido) | Runner self-hosted en un equipo personal |
|---|---|---|---|
| Seguridad | Clave SSH en GitHub y el puerto 22 abierto a los rangos de los runners | Solo `GITHUB_TOKEN` | Un repo público ejecutaría código de PRs de terceros en ese equipo |
| Costo | VM paga | Gratis en un repo público | Gratis, con el equipo encendido |
| Replicable para quien evalúa | Necesita su propia VM y secretos | Fork, habilitar Actions y push | Necesita registrar su propio runner |
| Lo que se pierde | — | No hay servicio permanente | — |

  Elegí el efímero porque cualquiera puede reproducirlo sin infraestructura ni secretos, y porque el flujo (estado vigente, deploy, healthcheck, rollback, puntero) es el mismo que con una VM.
- **buildx + QEMU para amd64 y arm64:** el Dockerfile no tiene `RUN`, así que la emulación casi no trabaja. La caché de capas usa el backend de GitHub Actions (`type=gha`).

### Desafío: ambientes, versionado y rollback

1. **Ambientes diferenciados.** Un push a `main` despliega a staging y un tag `vX.Y.Z` a production. Cada ambiente es un proyecto de Compose distinto (`craftech-staging` en el puerto 8082, `craftech-production` en el 8083), con su propio contenedor y su propio environment de GitHub.
2. **Versionado de imágenes.**
   - `sha-<src>` (12 caracteres del commit) es único por contenido e inmutable.
   - `vX.Y.Z` es el mismo digest que pasó por staging, retagueado sin reconstruir.
   - `staging` y `production` son punteros a lo que está desplegado.
   - `staging-ok-<digest>` registra que esa imagen pasó por staging; la promoción lo exige.
   - **No se publica `latest`.**
3. **Rollback.**
   - **Automático:** si la imagen nueva no pasa el healthcheck, `deploy.sh` vuelve a la anterior y el job falla sin mover el puntero.
   - **Manual:** `workflow_dispatch` con el ambiente y la versión; production solo acepta `vX.Y.Z`.
   - **Primer deploy fallido:** no hay a dónde volver, así que el job falla con un mensaje explícito.

### Verificación realizada

- `actionlint` 1.7.12 sin errores, incluido shellcheck sobre los scripts del workflow. `shellcheck` también pasa sobre `deploy.sh`.
- Simulación local con `deploy.sh`:

| Caso | Resultado |
|---|---|
| Primer deploy de staging con una imagen rota (nginx sin index) | Error "Primer deploy fallido…", exit 1, sin contenedor |
| Deploy de v1 a staging y a production | Exit 0, dos contenedores independientes (8082 y 8083) |
| v2 a staging (index modificado) | Staging muestra v2 y production sigue en v1 |
| Imagen rota a staging | Rollback automático a v2, exit 1 |
| Rollback manual de staging a v1 | Exit 0 |
| Repetir el mismo deploy | Exit 0, sin cambios |
| Ambiente inválido | Exit 2 con el uso correcto |

### Pruebas en GitHub

[Corridas en GitHub Actions](https://github.com/dalcalamarcos/devops-interview-ultimate/actions), en un repo propio:

| Corrida | Evento | Resultado | Duración |
|---|---|---|---|
| [#1](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51423078409) | Push a `main` (index `v1.0.0`) | Build multi-arch y deploy a staging | 1m 15s |
| [#2](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51423559309) | Tag `v1.0.0` | Promoción y deploy a production. El job `build` no corrió: no hubo rebuild. | 41s |
| [#3](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51423837087) | Push a `main` (index `v1.1.0`) | Build multi-arch y deploy a staging | 1m 15s |
| [#4](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51424294802) | Tag `v1.1.0` | Promoción y deploy a production, sin rebuild | 44s |
| [#5](https://github.com/dalcalamarcos/devops-interview-ultimate/actions/runs/51424834888) | *Run workflow*: production, `v1.0.0` | Rollback manual de production a `v1.0.0`, verificado en el log del job `deploy` | 43s |

Qué confirman:

- [x] Un push a `main` que cambia `index.html` construye la imagen y la despliega a staging.
- [x] Un tag después de staging se promueve sin reconstruir. La promoción exige `staging-ok-<digest>`, así que también confirma que el deploy a staging lo creó.
- [x] El paquete en GHCR se crea con `GITHUB_TOKEN`, sin secretos.
- [x] Rollback manual a production con una versión `v*`.

**No se probó en GitHub** (queda cubierto solo por el código, la simulación local o la documentación):

- [ ] **Rollback automático ante una falla:** una imagen que no pasa el healthcheck. Se probó en local con `deploy.sh` (ver [verificación](#verificación-realizada-1)), no en el runner.
- [ ] **Concurrencia:** dos deploys seguidos al mismo ambiente; el comportamiento descrito sale de la documentación de GitHub.
- [ ] Push que solo cambia el workflow (no debería reconstruir) y push que no toca `prueba-3/` (no debería correr).
- [ ] Tag creado antes de que termine staging, o con un nombre inválido (`v1`).
- [ ] `workflow_dispatch` a production con `sha-…` (debería rechazarlo).
- [ ] Manifiesto multi-arch en GHCR (`linux/amd64` y `linux/arm64`): el build terminó bien, pero no se inspeccionó el manifiesto.
- [ ] Aprobación manual de production: no se configuró el environment.

## Uso de IA

### Herramientas, MCPs y skills

- **Claude (chat):** para analizar la consigna, elaborar el prompt inicial de trabajo y revisar contra la consigna cada plan que proponía Claude Code. De esas revisiones salieron los hallazgos iniciales del código, los ajustes a los planes de las pruebas 2 y 3 y varias de las correcciones que figuran abajo. Yo los evalué y, los que aprobé, se los pasé a Claude Code.
- **Claude Code:** para el desarrollo, solo con sus herramientas nativas (lectura y edición de archivos, terminal, búsqueda web y navegador integrado).
- **MCPs y skills:** ninguno, porque trabajé desde un equipo que no es el habitual. De haberlos usado, habrían sido estos:
  - **AWS Documentation MCP:** consultar la documentación oficial al elegir y justificar servicios (prueba 1).
  - **AWS Pricing MCP:** obtener precios actualizados para la estimación de costos (prueba 1).
  - **Context7:** documentación al día de las librerías y herramientas usadas (pruebas 2 y 3).
  - **GitHub MCP:** revisar ejecuciones y logs del pipeline sin salir del editor (prueba 3).

### Cómo planteé el trabajo

Con Claude (chat) armé un prompt inicial con estos elementos:
- fases en orden (preparación, una por prueba y cierre);
- un plan que apruebo antes de escribir cualquier archivo, verificación con resultados reales y commits solo con mi OK;
- límites explícitos: no usar otras cuentas configuradas en el equipo, no hacer push, ningún secreto en el repo;
- una propuesta técnica de partida para cada prueba, que la IA debía cuestionar.

En cada fase, Claude Code proponía un plan; yo lo revisaba con Claude (chat) contra la consigna, evaluaba lo que salía de esa revisión y le pasaba a Claude Code los ajustes que aprobaba.

El primer commit es el repositorio original sin cambios, así el diff muestra exactamente qué se hizo.

### Prueba 1

- **Prompts:** el prompt inicial pedía el diagrama editable con su imagen, la descripción y los costos a partir de una propuesta de partida (AWS, 2 AZ, S3 + CloudFront, ECS Fargate, Aurora + DynamoDB, NAT por AZ), que la IA debía cuestionar, y que cada precio tuviera fuente y fecha, marcado como estimación propia hasta cargarlo yo en la calculadora.
- **Qué hizo Claude Code:** propuso ajustes al diseño, que aprobé: CloudFront como única entrada que también enruta `/api/*`, gateway endpoints para S3 y DynamoDB, y servicios de soporte en el diagrama. También generó el `.drawio` y lo exportó, obtuvo los precios de la AWS Price List API, calculó el desglose y los escenarios, y redactó la descripción y los costos.
- **Qué revisé y decidí yo:**
  - aprobé el plan y elegí la región `us-east-1`, el escenario de tráfico propuesto y no sumar SQS sin un caso concreto;
  - cargué la estimación en la [calculadora de AWS](https://calculator.aws/#/estimate?id=be699a4633f18481754f24b61e9e881f22f611cf) con los parámetros de `costos.md`: 733 USD/mes, contra 734 de la estimación propia. El formulario de VPC exige un NAT regional, así que cargué 1 zonal + 1 regional, con el mismo costo.
- **Conceptos aplicados:**
  - Defensa en capas por subnets: solo el ALB y el NAT son públicos.
  - Origen único detrás de una CDN, que evita CORS y concentra TLS y WAF.
  - Cómputo sin estado con escalado horizontal.
  - Separación entre réplica y failover.
  - Mitigación de fallas de dependencias externas: timeouts, reintentos con backoff y circuit breaker.
  - Costo fijo vs. variable: por qué duplicar el tráfico no duplica el costo.
  - Compromiso de capacidad (instancias reservadas) a cambio de flexibilidad.
- **Correcciones:** al cargar la calculadora apareció una inconsistencia de la estimación propia. Los supuestos excluían la capa gratuita, pero el costo de DynamoDB daba por cubiertos los 10 GB de almacenamiento (+2,50 USD). También confirmó el precio del NAT en `us-east-1`, que estaba tomado de un ejemplo de `us-east-2`.

### Prueba 2

- **Prompts:** el prompt inicial llevaba los hallazgos iniciales del código, que salieron de revisarlo con Claude (chat) (el `flush` en cada arranque, la URL de la API fija, el compose solo con la base, las credenciales versionadas y las versiones EOL), y una propuesta: Gunicorn, nginx con proxy de `/api/`, migraciones aparte, healthchecks y kind con un controller mantenido. Pedía que Claude Code lo confirmara antes de apoyarse en eso. Al aprobar el plan le pasé ajustes que salieron de revisarlo con Claude (chat) y que cambiaron el resultado:
  - documentar como deuda que Django 4.0 también está fuera de soporte;
  - controlar el fixture con una variable y revisar si el usuario era superusuario;
  - que `up.sh` actualice los pods cuando cambia el código;
  - resolver que nginx quede apuntando a una IP vieja del backend;
  - actualizar los README de la app;
  - dar los comandos de despliegue en la nube y explicar por qué no supervisor;
  - documentar, sin tocar el código, el 500 en el login al cambiar `SECRET_KEY`.
- **Qué hizo Claude Code:**
  - confirmó los problemas del código;
  - escribió los Dockerfiles, el `nginx.conf`, el compose, los manifests, `up.sh` y `down.sh`;
  - verificó todo en compose y en kind (build desde cero, tests, registro y login en el navegador, persistencia, idempotencia, actualización de imágenes) y comprobó el 500 del login;
  - redactó esta sección.
- **Qué revisé y decidí yo:**
  - evalué y aprobé los ajustes de la lista anterior;
  - elegí no actualizar Django y documentarlo como deuda;
  - elegí el nodo 1.34.11 cuando no había imagen 1.33 para kind 0.33, sin tocar mi kubectl;
  - detuve una segunda sesión de Claude Code que corría comandos de compose sobre el mismo repo e interfería con las pruebas (la detectó Claude Code);
  - probé a mano en el navegador:
    - en compose: registro, login y logout, y volví a entrar con el mismo usuario después de recrear el backend con `docker compose up -d --force-recreate backend`;
    - en kind: registro y login.
- **Conceptos aplicados:**
  - Configuración por entorno (12-factor): la misma imagen en todos los ambientes.
  - Imágenes multi-stage y mínimo privilegio: sin root, sin capabilities, sin compilador en runtime.
  - Un proceso por contenedor: el orquestador maneja reinicios, salud y logs.
  - Migraciones como tarea única, separadas del arranque, para no competir entre réplicas.
  - Liveness y readiness: un probe que no depende de la base evita reinicios en cascada.
  - Reverse proxy de mismo origen: sin CORS y sin URLs por ambiente en el build.
  - Despliegue declarativo e idempotente: aplicar dos veces da el mismo estado.
  - Tags de imagen inmutables derivados del contenido, para que un cambio dispare el rollout.
  - ConfigMap y Secret con hash en el nombre: un cambio de configuración recrea los pods.
  - StatefulSet con volumen persistente para datos que sobreviven al pod.
  - Política de compatibilidad de versiones entre kubectl y el API server.
- **Correcciones:**
  - Claude Code propuso fijar el nodo en 1.33 sin verificar: kind 0.33 no publica esa imagen.
  - Errores que aparecieron al verificar y se corrigieron:
    - a `psycopg2` le faltaban los headers de libc (`libc6-dev`);
    - el healthcheck del frontend usaba `localhost`, que resolvía a IPv6 mientras nginx escucha en IPv4;
    - `migrate` y `backend` construían la misma imagen dos veces;
    - gunicorn 27 intentaba crear un socket de control en un home inexistente;
    - con provenance activado, el ID de la imagen cambiaba en cada build y rompía el criterio de tags por contenido.
  - La revisión del plan con Claude (chat) marcó dos problemas que el plan no cubría: con el mismo tag los pods no se actualizan, y nginx puede quedar con la IP vieja del backend. Los evalué y se los pasé a Claude Code.

### Prueba 3

- **Prompts:** el prompt inicial proponía GitHub Actions + GHCR + Compose, con staging en `main`, production por tag promoviendo la misma imagen, tags por SHA y versión, rollback automático y manual, permisos mínimos y concurrencia por ambiente. Pedía comparar dónde desplegar (VM por SSH, efímero en el runner, runner self-hosted) y tener en cuenta que `paths` no aplica a tags, que GHCR exige minúsculas y que hay que soportar arm64 y amd64. Al aprobar el plan le pasé ajustes que salieron de revisarlo con Claude (chat):
  - no pisar `sha-<src>` cuando solo cambia el workflow;
  - contemplar el primer deploy sin versión anterior y probarlo;
  - revisar cómo funciona realmente la concurrencia y qué implica para production;
  - en `workflow_dispatch`, aceptar solo versiones `v*` para production y pasar los inputs como variables de entorno;
  - checkout con historial completo;
  - nombrar el compose igual que en la prueba 2;
  - decir sin vueltas que no hay un servicio permanente, mostrar cómo sería con una VM y aclarar los pasos del fork y del tag.
- **Qué hizo Claude Code:**
  - comparó las opciones de deploy;
  - escribió el Dockerfile, el compose, `deploy.sh` y el workflow;
  - consultó la documentación de concurrencia y las versiones de las actions;
  - validó con actionlint y shellcheck;
  - simuló en local deploys, una imagen rota, el rollback y el primer deploy fallido;
  - redactó esta sección.
- **Qué revisé y decidí yo:**
  - elegí el deploy efímero con punteros en el registro;
  - elegí exigir `staging-ok` para promover a production;
  - elegí documentar la aprobación manual de production en lugar de configurarla;
  - elegí mantener la concurrencia por defecto, documentada, en lugar de `queue: max`;
  - evalué y aprobé los 7 ajustes de la lista anterior;
  - corrí el pipeline en un repo propio ([corridas](https://github.com/dalcalamarcos/devops-interview-ultimate/actions)): dos ciclos push a `main` → staging y tag → production (`v1.0.0` y `v1.1.0`), y un rollback manual de production a `v1.0.0`, que verifiqué en el log del job `deploy`. Para ver qué versión sirve cada ambiente, agregué la versión al título y al encabezado de `index.html`;
  - el rollback automático y la concurrencia no los probé en GitHub.
- **Conceptos aplicados:**
  - Build once, promote many: production recibe el mismo digest que se probó, sin reconstruir.
  - Tags inmutables por contenido, más punteros móviles para el estado de cada ambiente.
  - El registro como fuente de verdad cuando el entorno de ejecución es efímero.
  - Deploy condicionado al healthcheck, con rollback automático.
  - Mínimo privilegio en `GITHUB_TOKEN` y actions fijadas por SHA (cadena de suministro).
  - Prevención de inyección en scripts: inputs como variables de entorno.
  - Grupos de concurrencia para serializar deploys por ambiente.
  - Builds multi-arquitectura con buildx.
- **Correcciones:**
  - En el plan, Claude Code describió que la concurrencia "encola" los deploys. La revisión con Claude (chat) marcó que GitHub conserva una sola corrida pendiente y cancela la anterior, y la documentación lo confirmó.
  - La misma revisión marcó el problema de pisar `sha-<src>` cuando solo cambia el workflow y el caso del primer deploy sin versión anterior. Los evalué y se los pasé a Claude Code.
  - Al verificar:
    - el `run` por defecto de GitHub no tiene `pipefail`, y un fallo antes de `| jq` pasaba desapercibido: se agregó `shell: bash`;
    - shellcheck encontró en `prueba-2/k8s/up.sh` una condición de carrera con `grep -q` bajo `pipefail`, corregida en un commit aparte.
