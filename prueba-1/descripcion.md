# Prueba 1 — Arquitectura en AWS

![Diagrama de red](arquitectura.png)

Diagrama editable: [`arquitectura.drawio`](arquitectura.drawio). Costos: [`costos.md`](costos.md).

## Arquitectura y decisiones

La aplicación corre en una sola región (`us-east-1`), repartida en **dos zonas de disponibilidad**. La VPC tiene tres capas de subnets por AZ: **pública** (ALB y NAT), **privada de aplicación** (contenedores) y **privada de datos** (base relacional). Solo el ALB y los NAT tienen IP pública.

- **CloudFront como única entrada.** Sirve el build de React desde S3 y enruta `/api/*` al ALB. Con un solo dominio no hace falta CORS, el TLS y la caché quedan en el edge y la protección está en un único punto. El bucket es privado y solo CloudFront lo lee (OAC). El ALB solo acepta tráfico desde CloudFront: el security group usa la prefix list administrada de CloudFront y el listener exige un header secreto.
- **AWS WAF** asociado a CloudFront. Usa reglas administradas (OWASP comunes, entradas maliciosas conocidas, reputación de IP) y un rate limit por IP. **Route 53** resuelve el dominio con un alias a CloudFront.
- **ECS Fargate detrás de un ALB.** El backend Django + Gunicorn corre como contenedor sin administrar servidores. Elegí Fargate antes que EKS porque para un solo servicio la operación de un cluster no se justifica. Lo elegí antes que Lambda por el modelo de Django (procesos largos, pool de conexiones). Las tasks usan ARM (Graviton), que es alrededor de un 20% más barato. El servicio escala por CPU y por requests por target, con un mínimo de 2 tasks (una por AZ) y un máximo de 8.
- **Aurora PostgreSQL** con un writer en la AZ A y una réplica en la AZ B. El almacenamiento se replica en 6 copias sobre 3 AZ. Si cae el writer, la réplica se promueve en menos de un minuto y además absorbe lecturas. Lo elegí antes que RDS Multi-AZ clásico porque ahí el standby no atiende lecturas y el failover es más lento.
- **DynamoDB on-demand** como base no relacional (sesiones, eventos, datos sin esquema fijo). Es un servicio administrado y regional, replicado en 3 AZ, que se paga por request. Se accede por un **gateway endpoint**, sin pasar por el NAT y sin costo.
- **Microservicios externos.** Las llamadas salen por un **NAT Gateway por AZ**, para que la caída de una AZ no corte la salida de la otra. El cliente HTTP del backend aplica timeouts, reintentos con backoff y circuit breaker, de modo que una dependencia lenta no agote los workers.
- **Servicios de soporte:** ECR (imágenes), Secrets Manager (credenciales de Aurora con rotación) y CloudWatch (logs, métricas, alarmas y la señal de autoscaling).

## Cómo se cumple cada requisito

| Requisito | Cómo se cumple |
|---|---|
| Cargas variables | Las tasks de ECS escalan horizontalmente (de 2 a 8). CloudFront absorbe el contenido estático en el edge. DynamoDB on-demand y Aurora con réplica de lectura acompañan los picos sin aprovisionar. |
| Alta disponibilidad | Todo está duplicado en 2 AZ: ALB, tasks, NAT y Aurora (writer + réplica con failover automático). CloudFront, S3, DynamoDB y Route 53 son multi-AZ por diseño. |
| Frontend en JavaScript | El build de React es estático en S3 y se distribuye por CloudFront. No necesita servidores. |
| Base relacional y no relacional | Aurora PostgreSQL (relacional) y DynamoDB (no relacional), ambas en subnets o endpoints privados. |
| Consumo de 2 microservicios externos | Salida HTTPS por NAT Gateway (uno por AZ), con timeouts, reintentos y circuit breaker en el cliente. |
| Soluciones distribuidas | CDN global (CloudFront), balanceo entre AZ, contenedores replicados sin estado, almacenamiento de Aurora y DynamoDB replicado en 3 AZ. |

## Alternativas descartadas

- **3 AZ:** más resiliencia, pero suma un NAT y más tasks mínimas. Con 2 AZ se cubre la caída de una zona, y el almacenamiento de datos ya usa 3.
- **ALB público con CORS:** obliga a tener dos dominios, dos puntos de WAF y a exponer el ALB a internet.
- **Interface endpoints (ECR, Logs, Secrets Manager):** sacarían ese tráfico del NAT, pero cuestan unos USD 7 por mes por endpoint y AZ. Los sumaría si el volumen de pulls y logs lo justifica.
