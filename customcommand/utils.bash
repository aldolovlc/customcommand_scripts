# Librería de funciones para ficheros customcommand
#
# Autor: Alberto Domínguez (aldolo.vlc@gmail.com)
# Licencia: MIT (en serio, a quién le va a interesar esto)
# Fecha: 2026-08-16T13:05:39


# Lo primero que hacemos es comprobar, sin usar bashismos, que el shell es BASH
# 5.3 mínimo. Si no, darán error los command substitution con el formato nuevo.
# Si, no se debe ejecutar código haciendo source a un fichero, pero mira...
bash_version_error(){
  printf '%s\n' 'Error: Necesario BASH 5.3 o superior' >&2
  printf '%s %s %s\n' 'icon:ZGlhbG9nLWVycm9yLXN5bWJvbGlj' \
                      'tooltip:TmVjZXNhcmlvIEJBU0ggNS4zIG8gc3VwZXJpb3I=' \
                      'text:RXJyb3I='
  exit 1
}
[ "${BASH_VERSINFO[0]:-0}" -lt 5 ] \
  && bash_version_error
[ "${BASH_VERSINFO[0]:-0}" -eq 5 ] \
  && [ "${BASH_VERSINFO[1]:-0}" -lt 3 ] \
  && bash_version_error

# Funciones para detectar que programas que no sean essential estén instalados
# Puede comprobar varios a la vez. Da error si al menos uno falla.
comprueba_dependencias(){
  local i
  for i in "$@" ; do
    command -v "$i" >/dev/null 2>&1 || return 1
  done
  return 0
}

# Imprime (generalmente en la ayuda) qué dependencias están o no disponibles
# Puede comprobar varios a la vez. Da error si al menos uno falla.
imprime_dependencias(){
  local -i r=0
  local i
  printf '%s\n\n' "$1" #Para qué son la dependencias
  shift
  for i in "$@" ; do
    if command -v "$i" >/dev/null 2>&1 ; then
      printf ' %s → Disponible\n' "$i"
    else
      printf ' %s ↛ No disponible\n' "$i"
      (( r++ ))
    fi
  done
  return "$r"
}

# Cambia el contenido del widget
# $1 texto, $2 icono, $3 tooltip
cambia_widget(){
  local t='' i='' tt=''
  [[ $1 != notext ]] && t="text:${ printf '%s' "$1" | base64 -w 0 ; }"
  [[ $2 != noicon ]] && i="icon:$2"
  [[ $3 != notooltip ]] && tt="tooltip:${ printf '%s' "$3" | base64 -w 0 ; }"
  [[ -n $t || -n $i || -n $tt ]] && printf '%s %s %s\n' "$t" "$i" "$tt"
}

# Muestra explicación en el widget de por qué ha fallado el script y lo finaliza
# En la configuración del widget hay que indicar que se reactive pasado el
# tiempo suficiente.
readonly icono_error="${ printf '%s' 'dialog-error-symbolic' | base64 -w 0 ; }"
die(){
  cambia_widget "Error" "$icono_error" "$1"
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

# Para nuestros scripts necesitamos que la variable XDG_RUNTIME_DIR exista
[[ -z $XDG_RUNTIME_DIR ]] \
  && die 'El script necesita acceder a la variable de entorno XDG_RUNTIME_DIR'

# Imprimimos las variables para debugear
# $1: El contexto. Algo que te ayude. $2...: Nombres de variable.
# Distinge entre variables no declaradas, declaradas pero no inicializadas
# y variables normales
debug(){
  [[ -n $DEBUG ]] || return 0

  local -i debug_counter
  local debug_i debug_s debug_t

  for (( debug_counter=0 ; debug_counter<COLUMNS ; debug_counter++ )) ; do
    printf '%c' '_' >&2
  done
  printf '\nDEBUG: %s\n' "$1" >&2
  shift
  for debug_i in "$@" ; do
    if debug_s="${ declare -p "$debug_i" 2>/dev/null ; }" ; then
      debug_t="${ printf '%s' "$debug_s" | cut -d ' ' -f 3- ; }"
      if [[ $debug_i == "$debug_t" ]] ; then
        printf '%s=declared\n' "$debug_i" >&2
      else
        printf '%s\n' "$debug_t" >&2
      fi
    else
      printf '%s=unset\n' "$debug_i" >&2
    fi
  done
}

# Busca una linea de configuración concreta en los ficheros
# $1: opcion. $2... Ficheros, ordenados por preferencia
# Debemos tener en cuenta la posibilidad de datos maliciosos que sea necesario
# escapar
busca_opcion_conf(){
  local busca=$1 f op val
  shift
  for f in "$@" ; do
    while IFS='=' read -r op val ; do
      if [[ $op == "$busca" && -n "$val" ]] ; then
        printf '%s' "$val"
        return 0
      fi
    done 2>/dev/null <"$f"
  done
  return 1
}

# Envía una orden al widget que tengamos en marcha
# El primer parámetro será el nombre del named pipe en el que el script recibe
# las órdenes y el resto de parámetros se enviarán cada uno en una linea.
# Si queremos mostrar un error con qarma, mejor en el programa para no poner
# más dependencias en la librería
envia_orden(){
  local p=$1
  if [[ -p $p ]] && exec 3<>"$p" && ! flock -n 3 && shift && (( $# > 0 )); then
    printf '%s\n' "$*" >&3
    return 0
  fi
  exec 3>&-
  return 1
}

# Creamos un directorio para ficheros temporales
# Esperemos que el sistema tenga un directorio temporal basado en tmpfs
crear_directorio_tmp(){
  local c=$1
  local r
  if [[ -n $c ]] && r="${ mktemp -d "$c"-XXX ; }" ; then
    printf '%s\n' "$r"
  else
    die 'Error creando directorio personal'
  fi
}

# Declaramos la variable OFFSET para saber la diferencia entre el EPOCH UTC y el
# EPOCH local
printf -v z '%(%z)T' -1 # Calculamos el offset en segundos entre EPOCH y EPOCH
declare -i offset       # local que gnuplot no entiende otra cosa
(( offset = ${z:0:1}1 * ( 10#${z:1:2} * 3600 + 10#${z:3:2} * 60 ) ))
#           ↑ Signo (se multiplicará el número de segundos por +1 o -1)
#                         ↑ Horas, multiplicado por los segundos que hay en una
#                           hora, y especificando base 10 para que 08 y 09 no
#                           los considere octal y falle.
#                                              ↑ Minutos, las mismas
#                                                consideraciones que con las
#                                                horas
readonly offset
unset z

# Esta librería toma como parámetro un número entero positivo o negativo
# al que consideraremos bytes, y lo convierte a un numero con multiplos
# con un decimal como máximo
convert_b_to_h(){
  local -i c_restos d r n=$1
  # Un entero de 64 bits no puede ser mayor que varios Exabytes. Por si acaso...
  local s='' c_unidades unidades='k M G T P E Z Y R Q'
  # Los restos son los resultados de ver el módulo de 1024 entre 0, 100, 200
  # hasta 900. Sirve para poder mostrar valores con un decimal.
  local -a restos=( 0 103 205 308 410 512 615 717 820 922 )
  # Tenemos en cuenta el signo para mostrar valores negativos
  if (( n < 0 )) ; then
    s='-'
    (( n = -n ))
  fi
  if (( n < 1024 )) ; then
    # Si el número es menor de 1024, son bytes. Se imprime y se sale.
    printf '%s%d B' "$s" "$n"
  else
    for c_unidades in $unidades ; do
      # Como para cuando vuelva a ver esto no me acordaré:  n>>10 -> n/1024
      #                                                    n&1024 -> n%1024
      #                                             n&-1024 -> test n>=1024
      (( d = n >> 10 , r = n & 1023 )) # Intentando cambiar operaciones por
      if (( d & -1024 )) ; then        # bitwise como si yo fuese un genio
        (( n = d ))                    # y los programadores de BASH lerdos.
      else
        # Hemos llegado dividiendo a un número que es menor de 1024 y tenemos
        # su resto. Ahora calcularemos su primer decimal EN BASE 10
        for (( c_restos = 9 ; c_restos >= 0 ; c_restos-- )) ; do
          if (( r >= restos[c_restos] )) ; then
            printf '%s%d.%c %siB' "$s" "$d" "$c_restos" "$c_unidades"
            return 0
          fi
        done
      fi
    done
  fi
}

# Queremos que el script que haga source no falle.
true
