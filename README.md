# DevOps Interview — Prueba Técnica (Craftech)

> **Importante:** la prueba técnica completa debe ser entregada en un único repositorio.
>
> El enunciado original de cada prueba se encuentra en [`prueba-tecnica.pdf`](prueba-tecnica.pdf).

## Índice

- [Estructura del repositorio](#estructura-del-repositorio)
- [Requisitos previos](#requisitos-previos)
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

## Prueba 1 — Diagrama de red

### Entregables

- Diagrama: [`arquitectura.png`](prueba-1/arquitectura.png) (editable en [`arquitectura.drawio`](prueba-1/arquitectura.drawio), con draw.io).
- Descripción, decisiones y cumplimiento de cada requisito: [`descripcion.md`](prueba-1/descripcion.md).
- Estimación de costos y trade-offs: [`costos.md`](prueba-1/costos.md).

![Diagrama de red](prueba-1/arquitectura.png)

### Resumen de la arquitectura

AWS en `us-east-1`, con 2 zonas de disponibilidad y subnets públicas, privadas de aplicación y privadas de datos. CloudFront es la única entrada: sirve el frontend React desde S3 y enruta `/api/*` a un ALB, con WAF delante y Route 53 para el DNS. El backend corre en ECS Fargate con autoscaling entre 2 y 8 tasks. Los datos van en Aurora PostgreSQL (writer más una réplica en la otra AZ) y en DynamoDB on-demand, a la que se accede por un gateway endpoint. Los dos microservicios externos se consumen por un NAT Gateway en cada AZ, con timeouts, reintentos y circuit breaker.

### Desafío: estimación de costos

Unos **734 USD/mes** para 30 M de requests de API y 500 GB de salida por mes. Aurora representa el 58%. Con un presupuesto 30% menor, el costo baja a unos 495 USD/mes con una instancia reservada para el writer, la réplica en `t4g.medium` y un solo NAT, a cambio de perder capacidad tras un failover y la salida redundante. Con el tráfico duplicado sube a unos 975 USD/mes (+33%), porque la mayor parte del costo es fija. Los números son una estimación propia hecha con la AWS Price List API; los parámetros para cargarlos en la calculadora están en [`costos.md`](prueba-1/costos.md#parámetros-para-la-calculadora).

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

### Pipeline

_Pendiente._

### Cómo replicar el entorno

_Pendiente._

### Justificación de herramientas y plataforma

_Pendiente._

### Desafío: ambientes, versionado y rollback

_Pendiente._

### Pruebas pendientes en GitHub

_Pendiente._

## Uso de IA

### Herramientas, MCPs y skills

- **Claude (chat):** para analizar la consigna y elaborar el prompt inicial de trabajo.
- **Claude Code:** para el desarrollo, solo con sus herramientas nativas (lectura y edición de archivos, terminal, búsqueda web).
- **MCPs y skills:** ninguno, porque trabajé desde un equipo que no es el habitual. De haberlos usado, habrían sido estos:
  - **AWS Documentation MCP:** consultar la documentación oficial al elegir y justificar servicios (prueba 1).
  - **AWS Pricing MCP:** obtener precios actualizados para la estimación de costos (prueba 1).
  - **Context7:** documentación al día de las librerías y herramientas usadas (pruebas 2 y 3).
  - **GitHub MCP:** revisar ejecuciones y logs del pipeline sin salir del editor (prueba 3).

### Cómo planteé el trabajo

Con Claude armé un prompt inicial con estos elementos:
- fases en orden (preparación, una por prueba y cierre);
- un plan que apruebo antes de escribir cualquier archivo, verificación con resultados reales y commits solo con mi OK;
- límites explícitos: no usar mis cuentas laborales, no hacer push, ningún secreto en el repo;
- una propuesta técnica de partida para cada prueba, que la IA debía cuestionar.

El primer commit es el repositorio original sin cambios, así el diff muestra exactamente qué se hizo.

### Prueba 1

- **Prompts:** pedí el diagrama editable con su imagen, la descripción y los costos a partir de mi propuesta (AWS, 2 AZ, S3 + CloudFront, ECS Fargate, Aurora + DynamoDB, NAT por AZ). Le pedí que cuestionara la propuesta y que cada precio tuviera fuente y fecha, marcado como estimación propia hasta cargarlo yo en la calculadora.
- **Qué hizo la IA:** propuso los ajustes al diseño, que aprobé: CloudFront como única entrada que también enruta `/api/*`, gateway endpoints para S3 y DynamoDB, y servicios de soporte en el diagrama. También generó el `.drawio` y lo exportó, obtuvo los precios de la AWS Price List API, calculó el desglose y los escenarios, y redactó la descripción y los costos.
- **Qué revisé y decidí yo:** aprobé el plan con la región `us-east-1`, el escenario de tráfico propuesto y la decisión de no sumar SQS sin un caso concreto.
- **Conceptos aplicados:**
  - Defensa en capas por subnets: solo el ALB y el NAT son públicos.
  - Origen único detrás de una CDN, que evita CORS y concentra TLS y WAF.
  - Cómputo sin estado con escalado horizontal.
  - Separación entre réplica y failover.
  - Mitigación de fallas de dependencias externas: timeouts, reintentos con backoff y circuit breaker.
  - Costo fijo vs. variable: por qué duplicar el tráfico no duplica el costo.
  - Compromiso de capacidad (instancias reservadas) a cambio de flexibilidad.
- **Correcciones:** ninguna por ahora.

### Prueba 2

- **Prompts:** le pasé a la IA lo que yo había visto en el código (el `flush` en cada arranque, la URL de la API fija, el compose solo con la base, las credenciales versionadas y las versiones EOL) junto con una propuesta: Gunicorn, nginx con proxy de `/api/`, migraciones aparte, healthchecks y kind con un controller mantenido. Le pedí que lo confirmara antes de apoyarse en eso. Al aprobar el plan agregué ajustes que cambiaron el resultado:
  - documentar como deuda que Django 4.0 también está fuera de soporte;
  - controlar el fixture con una variable y revisar si el usuario era superusuario;
  - que `up.sh` actualice los pods cuando cambia el código;
  - resolver que nginx quede apuntando a una IP vieja del backend;
  - actualizar los README de la app;
  - dar los comandos de despliegue en la nube y explicar por qué no supervisor;
  - documentar, sin tocar el código, el 500 en el login al cambiar `SECRET_KEY`.
- **Qué hizo la IA:**
  - confirmó los problemas del código;
  - escribió los Dockerfiles, el `nginx.conf`, el compose, los manifests, `up.sh` y `down.sh`;
  - verificó todo en compose y en kind (build desde cero, tests, registro y login en el navegador, persistencia, idempotencia, actualización de imágenes) y comprobó el 500 del login;
  - redactó esta sección.
- **Qué revisé y decidí yo:**
  - los ajustes de la lista anterior;
  - no actualizar Django;
  - usar el nodo 1.34.11 cuando no había imagen 1.33 para kind 0.33, sin tocar mi kubectl;
  - frenar una segunda sesión de Claude Code que corría comandos de compose sobre el mismo repo e interfería con las pruebas.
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
  - La IA propuso fijar el nodo en 1.33 sin verificar: kind 0.33 no publica esa imagen.
  - Errores que aparecieron al verificar y se corrigieron:
    - a `psycopg2` le faltaban los headers de libc (`libc6-dev`);
    - el healthcheck del frontend usaba `localhost`, que resolvía a IPv6 mientras nginx escucha en IPv4;
    - `migrate` y `backend` construían la misma imagen dos veces;
    - gunicorn 27 intentaba crear un socket de control en un home inexistente;
    - con provenance activado, el ID de la imagen cambiaba en cada build y rompía el criterio de tags por contenido.
  - Yo señalé dos problemas que el plan no cubría: con el mismo tag los pods no se actualizan, y nginx puede quedar con la IP vieja del backend.

### Prueba 3

_Pendiente._
