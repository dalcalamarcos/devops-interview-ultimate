# Prueba 1 — Estimación de costos

> **Estimación cargada en la [AWS Pricing Calculator](https://calculator.aws/#/estimate?id=be699a4633f18481754f24b61e9e881f22f611cf): 733,00 USD/mes** (12 meses: 8.796 USD), con precios del 2026-12-23. La estimación propia de este documento da 734,04 USD; las diferencias están en [contraste con la calculadora](#contraste-con-la-calculadora).
>
> Los precios unitarios salen de la AWS Price List Bulk API pública (`https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/<servicio>/current/us-east-1/index.json`), consultada el **2026-12-23**, salvo que se indique otra fuente. La tabla de [parámetros para la calculadora](#parámetros-para-la-calculadora) permite reproducir el cálculo.

## Supuestos

- **Región `us-east-1`:** es la más barata y la que tiene todos los servicios. `sa-east-1` daría menos latencia hacia Argentina, pero cuesta bastante más.
- **Tráfico:** unos 10.000 usuarios activos por día con 100 requests de API cada uno, o sea **30 M de requests de API por mes**. Eso da unos 12 req/s promedio y picos de alrededor de 60 req/s. A eso se suman 20 M de requests estáticos: **50 M de requests en CloudFront**.
- **Salida a internet:** **500 GB por mes** (la SPA pesa alrededor de 1,5 MB por usuario por día, con caché).
- **Backend:** tasks Fargate ARM de **0,5 vCPU y 1 GB**, con **3 tasks en promedio** (mínimo 2, una por AZ; máximo 8). Una task con 2 o 3 workers de Gunicorn atiende unos 20 req/s.
- **Aurora:** **2 × `db.r6g.large`** (2 vCPU, 16 GB), con 50 GB de datos y unas 200 M de I/O por mes (alrededor de 7 I/O de disco por request). Descarté las instancias `t4g`, que son burstable y AWS no las recomienda para producción con carga sostenida.
- **DynamoDB:** 10 M de escrituras y 50 M de lecturas por mes, 10 GB de datos (dentro de los 25 GB gratis).
- **NAT:** 100 GB procesados por mes: llamadas a los microservicios externos, pulls de ECR, logs y Secrets Manager.
- **Fuera del cálculo:** impuestos, plan de soporte, ambientes no productivos, capa gratuita y descuentos por compromiso (estos se analizan en los trade-offs).

## Desglose mensual

| Servicio | Cálculo | USD/mes |
|---|---|---:|
| CloudFront | 500 GB × 0,085 + 50 M req × 0,01/10k | 92,50 |
| AWS WAF | 1 web ACL × 5 + 4 reglas × 1 + 50 M req × 0,60/M | 39,00 |
| Route 53 | 1 zona × 0,50 (las consultas alias a CloudFront no se cobran) | 0,50 |
| S3 | 1 GB × 0,023 | 0,02 |
| ALB | 730 h × 0,0225 + 1 LCU promedio × 730 h × 0,008 | 22,27 |
| ECS Fargate (ARM) | 3 tasks × 730 h × (0,5 vCPU × 0,03238 + 1 GB × 0,00356) | 43,25 |
| Aurora PostgreSQL | 2 × 730 h × 0,26 + 50 GB × 0,10 + 200 M I/O × 0,20/M | 424,60 |
| DynamoDB | 10 M WRU × 0,625/M + 50 M RRU × 0,125/M | 12,50 |
| NAT Gateway (×2) | 2 × 730 h × 0,045 + 100 GB × 0,045 | 70,20 |
| IPv4 públicas | 4 IP (2 de NAT, 2 del ALB) × 730 h × 0,005 | 14,60 |
| Secrets Manager | 2 secretos × 0,40 | 0,80 |
| CloudWatch | 20 GB de logs × 0,50 + 20 GB almacenados × 0,03 + 10 alarmas × 0,10 | 11,60 |
| ECR | 2 GB × 0,10 | 0,20 |
| Transferencia entre AZ | 100 GB × 0,01 en cada sentido | 2,00 |
| **Total** | | **≈ 734** |

Aurora es el 58% del total. Casi todo el resto del costo fijo son las horas de NAT, ALB e IPv4.

### Precios unitarios y fuentes

| Precio | Fuente (archivo de la Price List, fecha de publicación) |
|---|---|
| CloudFront: 0,085 USD/GB (primeros 10 TB, EE. UU.); 0,01 USD/10k requests HTTPS | `AmazonCloudFront`, 2026-12-18 |
| WAF: 5 USD por web ACL; 1 USD por regla; 0,60 USD/M requests | `awswaf`, 2026-12-03 |
| Route 53: 0,50 USD por zona; 0,40 USD/M consultas | `AmazonRoute53`, 2026-12-10 |
| S3 Standard: 0,023 USD/GB-mes | `AmazonS3`, 2026-12-14 |
| ALB: 0,0225 USD/h; 0,008 USD por LCU-h | `AWSELB`, 2026-12-10 |
| Fargate ARM: 0,03238 USD por vCPU-h; 0,00356 USD por GB-h (x86: 0,04048 y 0,004445) | `AmazonECS`, 2026-12-10 |
| Aurora PostgreSQL: `db.r6g.large` 0,26 USD/h (reservada 1 año sin pago adelantado: 0,17); `db.t4g.medium` 0,073; `db.r6g.xlarge` 0,519; almacenamiento 0,10 USD/GB-mes; I/O 0,20 USD/M | `AmazonRDS`, 2026-12-18 |
| DynamoDB on-demand: 0,625 USD/M WRU; 0,125 USD/M RRU; 0,25 USD/GB-mes después de 25 GB | `AmazonDynamoDB`, 2026-12-10 |
| IPv4 pública: 0,005 USD/h; VPC endpoint de interfaz: 0,01 USD/h | `AmazonVPC`, 2026-12-14 |
| Secrets Manager: 0,40 USD por secreto | `AWSSecretsManager`, 2026-12-10 |
| CloudWatch: 0,50 USD/GB de logs ingeridos; 0,03 USD/GB-mes; 0,10 USD por alarma | `AmazonCloudWatch`, 2026-12-17 |
| ECR: 0,10 USD/GB-mes | `AmazonECR`, 2026-12-10 |
| Transferencia regional entre AZ: 0,01 USD/GB | `AWSDataTransfer`, 2026-12-16 |
| NAT Gateway: 0,045 USD/h; 0,045 USD/GB procesado | [Página de precios de VPC](https://aws.amazon.com/vpc/pricing/), consultada el 2026-12-23 (el ejemplo es de `us-east-2`). **Confirmado para `us-east-1` en la calculadora:** el total de VPC coincide (84,80 USD). |

## Contraste con la calculadora

[Estimación en la AWS Pricing Calculator](https://calculator.aws/#/estimate?id=be699a4633f18481754f24b61e9e881f22f611cf), cargada con los [parámetros de abajo](#parámetros-para-la-calculadora). Coincide con la estimación propia en 10 de 13 servicios:

| Servicio | Propia | Calculadora | Diferencia | Por qué |
|---|---:|---:|---:|---|
| Elastic Load Balancing | 22,27 | 19,23 | −3,04 | Con los parámetros de tráfico, la calculadora da unas 0,5 LCU promedio. La estimación propia redondeaba a 1 LCU. |
| Amazon DynamoDB | 12,50 | 15,00 | +2,50 | La calculadora cobra los 10 GB de almacenamiento (10 × 0,25). La estimación propia los daba por cubiertos por la capa gratuita, aunque los supuestos la excluyen: la calculadora es la consistente. |
| Amazon CloudWatch | 11,60 | 11,09 | −0,51 | La calculadora aplica compresión al almacenamiento de logs. |
| AWS Fargate | 43,25 | 43,26 | +0,01 | Redondeo. |
| **Total** | **734,04** | **733,00** | **−1,04** | |

Los trade-offs de abajo se calcularon sobre la estimación propia. Con una diferencia del 0,1%, las conclusiones no cambian: el objetivo de −30% pasa de ≤ 514 a ≤ 513 USD y el escenario recortado (≈ 495 USD) lo sigue cumpliendo.

## Trade-offs

### Presupuesto 30% menor (objetivo ≤ 514 USD)

| Cambio | Ahorro/mes | Qué se pierde |
|---|---:|---|
| Instancia reservada de 1 año, sin pago adelantado, para el writer (0,26 → 0,17 USD/h) | 65,70 | Flexibilidad: compromiso por un año con esa familia de instancia. |
| La réplica pasa a `db.t4g.medium` | 136,51 | Tras un failover la nueva writer es una instancia burstable de 4 GB: la performance queda degradada hasta escalarla. También baja la capacidad de lectura. |
| Un solo NAT Gateway | 36,50 | Si cae esa AZ, el backend pierde salida a los microservicios externos y a ECR/Secrets Manager, y no puede levantar tasks nuevas hasta recrear el NAT. |
| **Total** | **238,71** | **≈ 495 USD/mes (−32,5%)** |

No recorto WAF, las 2 AZ en el cómputo ni los backups: son los que protegen la disponibilidad y la seguridad, que es lo que pide la consigna. Otra palanca que no incluí es la capa gratuita permanente de CloudFront (1 TB y 10 M de requests por mes), que bajaría unos 52 USD si aplica a la cuenta. Hay que confirmarla en la calculadora.

### Tráfico duplicado

Sin cambios de arquitectura, el costo pasa de **≈ 734 a ≈ 975 USD/mes (+33%)**, no +100%: la parte fija (instancias de Aurora, horas de NAT, ALB e IPv4) no se mueve.

| Servicio | Hoy | ×2 |
|---|---:|---:|
| CloudFront | 92,50 | 185,00 |
| WAF | 39,00 | 69,00 |
| ECS Fargate (de 3 a 6 tasks en promedio) | 43,25 | 86,50 |
| Aurora (solo crece el I/O) | 424,60 | 464,60 |
| DynamoDB | 12,50 | 25,00 |
| ALB, NAT, CloudWatch, transferencia entre AZ | 106,07 | 129,01 |
| IPv4, Route 53, S3, Secrets Manager, ECR (no cambian) | 16,12 | 16,12 |
| **Total** | **734,04** | **975,23** |

Qué hay que ajustar y qué riesgo aparece:
- **Fargate:** subir el máximo de 8 a 16 tasks y vigilar que (workers × tasks) no supere el `max_connections` de Aurora. Si se acerca, conviene sumar RDS Proxy.
- **Aurora:** con unos 25 req/s promedio, un `r6g.large` debería alcanzar. Si el writer supera el 70% de CPU sostenido, hay dos opciones:
  - sumar una segunda réplica para lecturas: **≈ 1.165 USD/mes (+59%)**;
  - escalar a `r6g.xlarge`: +189 USD por instancia.
- **WAF:** revisar el umbral del rate limit.
- Con tráfico ×2, el recorte del 30% deja de ser seguro: una réplica `t4g.medium` no sostiene la carga si le toca ser writer.

## Parámetros para la calculadora

Región: **US East (N. Virginia)**, 730 h/mes, precios on-demand.

| Servicio en la calculadora | Parámetros |
|---|---|
| Amazon CloudFront | Estados Unidos: 500 GB de salida a internet; 50.000.000 de requests HTTPS |
| AWS WAF | 1 web ACL; 4 reglas; 50 M de requests |
| Amazon Route 53 | 1 hosted zone; consultas estándar: 0 (alias) |
| Amazon S3 | S3 Standard: 1 GB; requests: despreciables |
| Elastic Load Balancing | 1 Application Load Balancer; 300 GB procesados/mes; 12 conexiones nuevas/s; 12 req/s; duración media de conexión 10 s |
| AWS Fargate | Linux, ARM; 3 tasks; 24 h/día; 0,5 vCPU; 1 GB de memoria; 20 GB de almacenamiento efímero |
| Amazon Aurora PostgreSQL-Compatible | Aurora Standard; 2 nodos `db.r6g.large` on-demand; 50 GB de almacenamiento; 200 M de I/O/mes; backup adicional: 0 |
| Amazon DynamoDB | On-demand, clase Standard; 10 GB; 10 M de escrituras; 50 M de lecturas (consistentes) |
| Amazon VPC | 2 NAT Gateways; 100 GB procesados en total; 4 IPv4 públicas en uso. El formulario exige al menos un NAT regional: se cargó 1 zonal + 1 regional activo en 1 AZ, con el mismo costo que 2 zonales. |
| AWS Secrets Manager | 2 secretos; llamadas a la API despreciables |
| Amazon CloudWatch | 20 GB de logs ingeridos (Standard); 20 GB almacenados; 10 alarmas estándar |
| Amazon ECR | 2 GB almacenados |
| AWS Data Transfer | 100 GB entre AZ en la misma región |

Para el escenario de −30%: modificar Aurora (writer reservado de 1 año sin pago adelantado y la réplica como `db.t4g.medium` on-demand) y VPC (1 NAT Gateway y 3 IPv4).
