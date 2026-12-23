# Prueba 1 — Arquitectura en AWS

![Diagrama de red](arquitectura.png)

Diagrama editable: [`arquitectura.drawio`](arquitectura.drawio). Costos: [`costos.md`](costos.md).

## Arquitectura y decisiones

Una región (`us-east-1`) con **dos zonas de disponibilidad** y tres capas de subnets por AZ: pública (ALB y NAT, los únicos con IP pública), privada de aplicación y privada de datos.

- **CloudFront como única entrada:** sirve el build de React desde S3 (bucket privado, OAC) y enruta `/api/*` al ALB. Un solo dominio evita CORS y concentra TLS, caché y protección en el edge. El ALB solo acepta tráfico de CloudFront (prefix list administrada y header secreto).
- **AWS WAF** en CloudFront, con reglas administradas y rate limit por IP. **Route 53** resuelve el dominio con un alias.
- **ECS Fargate detrás del ALB** para Django + Gunicorn, sin servidores que administrar. EKS no se justifica para un solo servicio, y Lambda no encaja con procesos largos y pool de conexiones. Tasks ARM (Graviton), un 20% más baratas, que escalan por CPU y requests de 2 (una por AZ) a 8.
- **Aurora PostgreSQL:** writer en la AZ A y réplica en la B, que atiende lecturas y se promueve en menos de un minuto si cae el writer. El almacenamiento guarda 6 copias en 3 AZ. En RDS Multi-AZ clásico el standby no lee y el failover es más lento.
- **DynamoDB on-demand** para sesiones y eventos: regional, replicada en 3 AZ y paga por request. Se accede por un gateway endpoint, sin pasar por el NAT.
- **Microservicios externos** vía un **NAT Gateway por AZ**, para que la caída de una zona no corte la salida de la otra. El cliente HTTP aplica timeouts, reintentos con backoff y circuit breaker.
- **Soporte:** ECR, Secrets Manager (credenciales de Aurora con rotación) y CloudWatch (logs, métricas, alarmas y señal de autoscaling).

## Cómo se cumple cada requisito

| Requisito | Cómo se cumple |
|---|---|
| Cargas variables | ECS escala de 2 a 8 tasks; CloudFront absorbe el estático; DynamoDB on-demand y la réplica de Aurora acompañan los picos. |
| Alta disponibilidad | ALB, tasks, NAT y Aurora duplicados en 2 AZ, con failover automático. CloudFront, S3, DynamoDB y Route 53 son multi-AZ por diseño. |
| Frontend en JavaScript | Build estático de React en S3, distribuido por CloudFront. |
| Base relacional y no relacional | Aurora PostgreSQL y DynamoDB, en subnets o endpoints privados. |
| 2 microservicios externos | HTTPS saliente por NAT (uno por AZ), con timeouts, reintentos y circuit breaker. |
| Soluciones distribuidas | CDN global, balanceo entre AZ, contenedores replicados sin estado y almacenamiento replicado en 3 AZ. |

Alternativas descartadas: ver el [README](../README.md#alternativas-descartadas).
