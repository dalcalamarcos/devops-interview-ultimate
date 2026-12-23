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
│   ├── backend/
│   └── frontend/
├── prueba-3/            # nginx + CI/CD
└── prueba-tecnica.pdf   # Enunciado
```

_Pendiente._

## Requisitos previos

_Pendiente._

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

### Cómo compilar y levantar en local

_Pendiente._

### Cómo desplegar en la nube

_Pendiente._

### Decisiones

_Pendiente._

### Cambios al código de la aplicación

_Pendiente._

### Desafío: Kubernetes local con kind

_Pendiente._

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

_Pendiente._

### Prueba 3

_Pendiente._
