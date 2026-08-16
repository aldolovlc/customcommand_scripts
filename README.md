# Scripts para Custom Command
Colección de scripts de para el widget Custom Command del panel de LXQT. 

# ¿Cómo los instalo?
Hay varios scrips, cada uno con una opción -h que muestra las múltiples opciones. Generalmente todos necesitan la biblioteca utils.bash y algunos programas instalados. La ayuda de cada script listará las dependencias y en su caso, avisará de cuales faltan.

Las bibliotecas se intentarán leer del directorio /customcommand que será buscado en $XDG_DATA_HOME (~/.local/share por defecto) y en $XDG_DATA_DIRS (/usr/local/share y /usr/share por defecto)

Los scripts pueden ser copiados a cualquier lugar, pero se recomienda que puedan ser llamados desde el PATH.

# ¿Se necesita algún tema de iconos especial?
Todos los scripts funcionan con el tema de iconos Papyrus, pero los scripts tienen la opción de cargar una configuración para adaptar la salida a cualquier tema de iconos instalado.

# ¿Qué scripts hay por ahora?
* Customcommand-bateria: Muestra la batería disponible, emite notificaciones cuando el porcentaje baja del 20, 10 y 5% y genera gráficas de uso de la batería
* Customcommand-aemet: Muestra la previsión meteorológica de AEMET para una o varias localidades. Se puede elegir qué información mostrar en el widget y cuál a través del tooltip. Además, podremos generar informes para las próximas 48 horas.
* Customcommand-wifi: Mediante el comando iw, se muestra la red wifi a la que se está conectado, su velocidad teórica, la velocidad real y se informará mediante noificaciones cuando la red cambie, no esté disponible o pierda conectividad. Además, se mostrarán los datos de uso agregados por los diferentes puntos de acceso usados.
