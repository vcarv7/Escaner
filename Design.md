# Design.md

- **Tema:** solo claro. No se define variante oscura.
- **Uso:** los valores de este documento son la fuente única. No se deben introducir tonos, tamaños ni radios fuera de esta lista.
- **Alcance:** tipografía, color, espaciado, radios, sombras, tamaños, componentes base e iconografía.

---

## 1. Tipografía

### Familia

| Propiedad | Valor |
|---|---|
| Familia | **Titillium Web** |
| Pesos declarados | **400 Regular**, **600 SemiBold**, **700 Bold** |
| Peso intermedio | **500** para etiquetas; si la familia no lo incluye, se resuelve al peso más cercano |
| Cursivas | No se usan |

### Escala base

| Token | Tamaño | Peso habitual | Interlineado | Tracking | Uso |
|---|---:|---|---:|---:|---|
| Caption | **12 px** | 400 / 600 / 700 | 1.25 – 1.35 | 0 a 0.8 | Textos legales, chips, etiquetas de sección |
| Meta | **14 px** | 400 / 500 / 600 | 1.40 – 1.50 | 0 a 0.2 | Fechas, códigos, ayudas y metadatos |
| Body | **16 px** | 400 / 600 / 700 | 1.40 – 1.50 | 0 | Texto base, formularios y botones |
| Título | **20 px** | 600 / 700 | 1.20 – 1.30 | -0.25 | Títulos de tarjeta, sección y valores |
| Encabezado | **24 px** | 600 / 700 | 1.10 – 1.20 | -0.40 | Encabezados y marca |
| Display | **32 px** | 700 | 1.10 | -0.50 | Números y displays grandes |

### Tamaños auxiliares de componente

Estos tamaños existen solo dentro de un componente concreto. No se usan como texto general.

| Tamaño | Uso |
|---:|---|
| **13.5 px** | Badge o etiqueta compacta |
| **14.5 px** | Información secundaria dentro de una tarjeta |
| **18 px** | Título de estado vacío en versión compacta |
| **18.5 px** | Nombre principal dentro de una tarjeta |
| **22 px** | Título de estado vacío |
| **24 px** | Marca o título de barra superior |

### Pesos y jerarquía

| Peso | Uso |
|---|---|
| 400 | Cuerpo de texto, descripciones y metadatos |
| 500 | Etiquetas y ayudas que necesitan énfasis leve |
| 600 | Subtítulos, botones y etiquetas seleccionadas |
| 700 | Títulos, cifras principales, marca y botones primarios |

### Reglas

- Un mismo tipo de texto debe usar el mismo tamaño y peso en toda la aplicación.
- No usar tamaños intermedios fuera de la escala base y de los tamaños auxiliares.
- Los títulos llevan tracking negativo; las etiquetas de sección, tracking positivo.
- El texto debe adaptarse al escalado de accesibilidad del sistema sin recortarse.

---

## 2. Color

### Marca

| Token | Hex | Uso |
|---|---|---|
| Marca | `#CC092F` | Acciones principales, foco, iconos activos |
| Marca oscura | `#A50E27` | Estado pulsado o seleccionado |
| Marca suave | `#FDECEF` | Fondos de selección y estados suaves |
| Borde de marca | `#F7CFD3` | Bordes de elementos suaves de marca |
| Acento de marca | `#BE123C` | Botón flotante y acentos destacados |

### Escala de marca

| Paso | Hex |
|---|---|
| 50 | `#FFF1F2` |
| 100 | `#FFE4E6` |
| 500 | `#F43F5E` |
| 600 | `#E11D48` |
| 700 | `#BE123C` |
| 800 | `#9F1239` |

### Texto

| Token | Hex | Uso |
|---|---|---|
| Texto principal | `#0F172A` | Títulos, cifras y texto de máximo énfasis |
| Texto cuerpo | `#3D3D3D` | Cuerpo de texto sobre superficies claras |
| Texto secundario | `#475569` | Descripciones y etiquetas |
| Texto terciario | `#737373` | Metadatos y ayudas |
| Texto deshabilitado | `#999999` | Placeholders, iconos de apoyo y texto atenuado |
| Texto sobre marca | `#FFFFFF` | Texto e iconos sobre fondos de marca |

### Superficies

| Token | Hex | Uso |
|---|---|---|
| Fondo global | `#D0D0D0` | Fondo general de la aplicación |
| Superficie | `#FFFFFF` | Tarjetas, barras, diálogos y paneles |
| Superficie alterna | `#F6F7F8` | Fondos de campos y bloques suaves |
| Panel | `#FAFAFA` | Paneles internos y filas |
| Neutro suave | `#F1F5F9` | Chips, fondos de iconos y bloques neutros |

### Bordes y divisores

| Token | Valor | Uso |
|---|---|---|
| Borde | `#E5E7EB` | Bordes generales y divisores |
| Línea fina | `#E2E8F0` | Separadores dentro de tarjetas |
| Borde suave | `#F5F5F5` | Bordes de tarjetas y paneles |
| Borde de tarjeta | `rgba(153, 153, 153, 0.5)` | Contorno de tarjetas sobre fondo gris |
| Pista | `#E5E5E5` | Fondos de controles y pistas |

### Estados

| Token | Hex | Uso |
|---|---|---|
| Éxito | `#00A63E` | Confirmación y resultado correcto |
| Éxito suave | `#ECFDF5` | Fondo de confirmación |
| Éxito borde | `#A7F3D0` | Borde de confirmación |
| Éxito texto | `#047857` | Texto sobre fondo de confirmación |
| Advertencia | `#B45309` | Aviso y atención |
| Advertencia suave | `#FFFBEB` | Fondo de aviso |
| Advertencia borde | `#FDE68A` | Borde de aviso |
| Peligro | `#B91C1C` | Error, rechazo o acción destructiva |
| Peligro suave | `#FEF2F2` | Fondo de error |
| Peligro borde | `#FECACA` | Borde de error |
| Error de formulario | `#B00020` | Texto y borde de validación |
| Información | `#3B82F6` | Avisos informativos y acentos azules |
| Atención | `#FF9800` | Estados que requieren revisión |
| Rojo profundo | `#B71C1C` | Énfasis crítico |

### Acentos para avatares

| Paleta | Fondo | Borde | Texto |
|---|---|---|---|
| Rosa | `#FFF1F2` | `#FFE4E6` | `#BE123C` |
| Púrpura | `#F3E8FF` | `#E9D5FF` | `#7E22CE` |
| Ámbar | `#FEF9C3` | `#FEF08A` | `#A16207` |
| Cielo | `#E0F2FE` | `#BAE6FD` | `#0369A1` |

### Reglas

- El color de marca se usa para una sola acción principal por vista.
- Los estados siempre se acompañan de texto o icono; nunca se comunican solo con color.
- Los fondos suaves de estado usan el color semántico con baja saturación, no blanco puro.
- Mantener contraste AA entre texto y fondo.

---

## 3. Espaciado

Base: **4 px**.

| Token | Valor |
|---|---:|
| Espacio 1 | 4 px |
| Espacio 2 | 6 px |
| Espacio 3 | 8 px |
| Espacio 4 | 10 px |
| Espacio 5 | 12 px |
| Espacio 6 | 14 px |
| Espacio 7 | 16 px |
| Espacio 8 | 20 px |
| Espacio 9 | 24 px |
| Espacio 10 | 32 px |

| Uso | Valor |
|---|---:|
| Padding de página | 16 px |
| Padding de tarjeta | 16 px |
| Separación entre secciones | 16 px |
| Separación entre campos | 14 px |
| Separación entre icono y texto | 6 – 8 px |
| Separación entre elementos de una fila | 8 – 12 px |

---

## 4. Radios

| Token | Valor | Uso |
|---|---:|---|
| Radio mínimo | 4 px | Barras de progreso |
| Radio pequeño | 6 px | Etiquetas y badges compactos |
| Radio de control | 8 px | Botones y controles |
| Radio de interacción | 10 px | Áreas táctiles internas |
| Radio medio | 12 px | Inputs, chips, barras, avisos y paneles |
| Radio de tarjeta base | 14 px | Tarjetas estándar |
| Radio de tarjeta | 16 px | Tarjetas principales, diálogos y FAB |
| Píldora | 999 px | Botón de acceso y chips redondeados |

---

## 5. Sombras y elevación

### Sombra de tarjeta

```
0 2 12 rgba(15, 23, 42, 0.04)
0 1 3  rgba(15, 23, 42, 0.02)
```

### Sombra de tarjeta alternativa

```
0 2 10 -2 rgba(0, 0, 0, 0.04)
0 1 3  -1 rgba(0, 0, 0, 0.03)
```

### Sombra flotante

```
0 8 24 -4 rgba(190, 18, 60, 0.35)
```

### Sombra de marca circular

```
0 6 18 rgba(0, 0, 0, 0.08)
```

### Elevación

| Elemento | Elevación |
|---|---:|
| Barra superior | 0 |
| Tarjetas | 0 |
| Botón flotante | 4 |
| Aviso flotante | 8 |

Las tarjetas se separan del fondo con borde y sombra suave, no con elevación alta.

---

## 6. Tamaños y layout

| Elemento | Valor |
|---|---:|
| Alto de barra superior | 64 px |
| Botón flotante | 56 × 56 px |
| Área táctil mínima | 44 × 44 px |
| Avatar estándar | 40 px |
| Avatar grande | 48 px |
| Barra de progreso | 8 px de alto |
| Icono inline | 14 px |
| Icono denso | 18 px |
| Icono de botón | 20 px |
| Icono de métrica | 22 px |
| Icono estándar | 24 px |
| Icono de barra superior o FAB | 28 px |
| Icono de estado grande | 48 px |
| Breakpoint de layout | 600 px |
| Ancho máximo de contenido | 800 px |
| Input: padding horizontal y vertical | 16 px |
| Botón: padding vertical | 16 px |

---

## 7. Componentes base

### Barra superior

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Alto | 64 px |
| Elevación | 0 |
| Título | 20 px, 700, `#0F172A` |
| Iconos | 28 px |
| Padding horizontal | 16 px |
| Alineación | Título centrado o a la izquierda según el layout |

### Navegación inferior

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Indicador | `#FDECEF` |
| Icono seleccionado | `#CC092F` |
| Icono no seleccionado | `#3D3D3D` |
| Etiqueta seleccionada | 14 px, 600, `#0F172A` |
| Etiqueta no seleccionada | 14 px, 400, `#999999` |

### Tarjeta

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Radio | 16 px |
| Borde | 1 px `rgba(153, 153, 153, 0.5)` |
| Padding | 16 px |
| Elevación | 0 |
| Sombra | Sombra de tarjeta |

### Botón flotante

| Propiedad | Valor |
|---|---|
| Tamaño | 56 × 56 px |
| Radio | 16 px |
| Fondo | `#BE123C` |
| Icono | 28 px, `#FFFFFF` |
| Elevación | 4 |
| Deshabilitado | Fondo al 38 % de opacidad |

### Input

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Radio | 12 px |
| Borde | 1 px `#999999` |
| Borde enfocado | 1.5 px `#CC092F` |
| Borde de error | 1.5 px `#B00020` |
| Texto | 16 px, 400, `#0F172A` |
| Etiqueta | 14 px, 400, `#737373` |
| Padding | 16 px |
| Alto mínimo | 52 px |

### Botones

| Tipo | Fondo | Texto | Borde | Radio |
|---|---|---|---|---|
| Primario | `#CC092F` | `#FFFFFF`, 16 px, 700 | Ninguno | 8 px |
| Primario de acceso | `#CC092F` | `#FFFFFF`, 16 px, 700 | Ninguno | 999 px |
| Secundario | Transparente | `#CC092F`, 16 px, 600 | 1 px `#CC092F` | 8 px |
| Texto | Transparente | `#CC092F`, 16 px, 600 | Ninguno | 8 px |

- Padding vertical: 16 px.
- Alto mínimo: 48 px.
- Icono dentro del botón: 20 px.

### Chip

| Propiedad | Valor |
|---|---|
| Fondo | `#F1F5F9` |
| Texto | 14 px, 600, `#475569` |
| Radio | 12 px |
| Padding | 12 px horizontal, 8 px vertical |
| Alto | 32 px |
| Versión tocable | Alto mínimo 44 px |

### Badge

| Propiedad | Valor |
|---|---|
| Radio | 6 px |
| Padding | 8 px horizontal, 4 px vertical |
| Texto | 12 px, 700 |
| Éxito | Fondo `#ECFDF5`, borde `#A7F3D0`, texto `#047857` |
| Advertencia | Fondo `#FFFBEB`, borde `#FDE68A`, texto `#B45309` |
| Peligro | Fondo `#FEF2F2`, borde `#FECACA`, texto `#B91C1C` |
| Neutro | Fondo `#F1F5F9`, texto `#475569` |

### Avatar

| Propiedad | Valor |
|---|---|
| Forma | Círculo |
| Tamaño | 40 px o 48 px |
| Borde | 1 px `#E2E8F0` |
| Iniciales | 30 % del tamaño, 700, tracking -0.3 |
| Fondo | Una de las paletas de acentos para avatares |

### Diálogo

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Radio | 16 px |
| Título | 20 px, 700, `#0F172A` |
| Contenido | 16 px, 400, `#3D3D3D` |
| Acciones | 16 px, 600 |
| Padding | 24 px |

### Aviso flotante

| Propiedad | Valor |
|---|---|
| Radio | 12 px |
| Elevación | 8 |
| Texto | 20 px, 600, `#FFFFFF` |
| Padding | 24 px inicio, 8 px fin, 8 px arriba y abajo |
| Separación del borde | 16 px |
| Éxito | Fondo `#00A63E` |
| Advertencia | Fondo `#B45309` |
| Peligro | Fondo `#B91C1C` |
| Información | Fondo `#3B82F6` |

### Switch

| Propiedad | Valor |
|---|---|
| Pista activa | `#CC092F` |
| Pista inactiva | `#E5E5E5` |
| Pulgar activo | `#FFFFFF` |
| Pulgar inactivo | `#757575` |

### Divisor

| Propiedad | Valor |
|---|---|
| Grosor | 1 px |
| Color | `#E5E7EB` |

### Barra de progreso

| Propiedad | Valor |
|---|---|
| Alto | 8 px |
| Radio | 4 px |
| Pista | Color de la barra al 15 % de opacidad |
| Relleno | Color de la barra al 100 % |

### Etiqueta de sección

| Propiedad | Valor |
|---|---|
| Texto | 12 px, 700 |
| Tracking | 0.8 |
| Color | `#737373` |
| Transformación | Mayúsculas |

### Fila de opción

| Propiedad | Valor |
|---|---|
| Fondo | `#FFFFFF` |
| Radio | 12 px |
| Borde | 1 px `#E5E5E5` |
| Padding | 16 px horizontal, 12 px vertical |
| Texto | 14 px, 500, `#525252` |
| Texto seleccionado | 14 px, 600, `#A50E27` |
| Alto mínimo | 44 px |

### Estado vacío

| Propiedad | Valor |
|---|---|
| Título | 22 px, 700, `#0F172A` |
| Subtítulo | 16 px, 400, `#0F172A` al 60 % |
| Padding | 32 px |
| Versión compacta: título | 18 px, 700 |
| Versión compacta: subtítulo | 14 px, 400 |
| Versión compacta: padding | 16 px |

### Métrica

| Propiedad | Valor |
|---|---|
| Número | 20 px, 700, `#0F172A` |
| Etiqueta | 12 – 14 px |
| Icono | 22 px dentro de un círculo de 34 px |
| Fondo del icono | `#F1F5F9` |

---

## 8. Iconografía

- Estilo principal: **Material Icons**, variante outlined o rounded.
- No mezclar iconos rellenos y de línea en el mismo nivel jerárquico.
- Iconos personalizados: trazo de línea, lienzo de 24 × 24 px, grosor uniforme, color heredado del texto.
- Tamaños permitidos:

| Tamaño | Uso |
|---:|---|
| 14 px | Icono inline dentro de texto |
| 18 px | Interfaz densa |
| 20 px | Botones |
| 22 px | Métricas |
| 24 px | Icono estándar |
| 28 px | Barra superior y FAB |
| 48 px | Estados grandes y mensajes |

---

## 9. Reglas generales

1. Solo se usa el tema claro.
2. Todo color, tamaño, radio y sombra debe salir de este documento.
3. Una sola acción principal por vista, con el color de marca.
4. Los estados se comunican con color, texto e icono a la vez.
5. Las áreas táctiles nunca son menores a 44 × 44 px.
6. El texto respeta el escalado de accesibilidad y no se recorta.
7. Las tarjetas se separan con borde y sombra suave, no con elevación alta.
8. No se usan degradados, brillos ni sombras duras.
