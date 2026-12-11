#!/bin/bash


#-----------Funciones-----------
crear_usuario()
{
	read -p "Nombre del Usuario: " nombre
	read -p "Primer apellido: " apellido1
	read -p "Segundo apellido: " apellido2
	read -p "Grupo: " grupo
	read -s -p "Contraseña: " contrasena

	sleep 2
	#Generamos el login
	login=$(echo "${nombre:0:1}.${apellido1}" | tr -d ' ')



	#Comprobacion del login
	contador=1
	login_inicial=$login
	while id "$login" &>/dev/null
	do
		login="${login_inicial}${contador}"
		((contador++))
	done

	#Crear el grupo 
	if ! getent group "$grupo" &>/dev/null
	then
		groupadd "$grupo"
		echo "Grupo '$grupo' creado"
	fi

	useradd -m -g "$grupo" -c "$nombre $apellido1 $apellido2" "$login"

	#Poner la contraseña

	echo "$login:$contrasena" | chpasswd

	#Idicar si fue un exito 
	if id "$login" &>/dev/null
	then
		echo "usuario '$login' creado"
	else
	echo "No se pudo crear el usuario"
	fi

	read -p "Pulsa 1 para continuar"
}


#------------------------------------------------------------------

modificar_usuario(){
	grep -E '...' /etc/passwd | grep -v '..' | cut -d: -f1  #Mirar esta parte, es posible que no funcione#

	read -p  "Dime el usuario" login

	#Comprobamos que exista
	if ! id "$login" &>/dev/null
	then
		echo "El usuario introducido no existe"
		read -p "Pulsa 1 para regresar"
		sleep 1
		return
	fi

	while true
	do
		clear
		echo "Modificar al usuario:$login"
		echo "1.Deshabilitar la cuenta"
		echo "2.Habilitar la cuenta"
		echo "3.Añadir a un grupo"
		echo "4.Quitar de un grupo"
		echo "5.Cambiar clave "
		echo "6.Volver al menu principal"


		read -p "Elige una opcion" opcion

	case $opcion in
		1) usermod -L "$login"
		   echo "'$login' deshabilitado" ;;
		2) usermod -U "$login"
		   echo "cuenta '$login' habilitada";;
		3) read -p "Grupo para añadir (1asira,1asirb...) " grupo
		   IFS=',' read -ra lista <<< "$grupos"
		   for  g in "${lista[@]}"
		   do
			g=$(echo "$g" | xargs)
			if getent group "$g" &>/dev/null
			then
				usermod -aG "$g" "$login"
				echo "Exito al añadir al grupo '$g'"
			else
				echo "No se pudo añadir al grupo"
			fi
		   done
		   ;;
		4) read -p "Introduce el grupo a quitar" grupo
		   IFS=',' read -ra lista <<< "$grupos"
		   for g in "${lista[@]}"
		   do
		       g=$(echo "$g" | xargs)
		       	if getent group "$g" &>/dev/null
			then
				gpasswd -d "$login" "$g" &>/dev/null
				echo "Grupo '$g' retirado "
			else
				echo "No se pudo quitar del grupo"
			fi
		 done
		 ;;
		5) read -s -p "Nueva contraseña: "  contrasena
		   echo "$login:$contrasena" | chpasswd
		   echo "Contraseña cambiada"
		;;
		6) echo "Regresando al menu principal"
		   sleep 1
		   return
		;;
		*) echo "opcion no valida"
		;;
	esac
	read -p "Regresar"
done
}

#------------------------------------------------------------------

eliminar_usuario()
{
	echo "Usuarios disponibles:"
	awk -F: '$3>=1000 && $1!="nobody"{print $1}' /etc/passwd

	read -p "Introduce el login del ususario: " login

	#Comprobar que el usuario exista
	if ! id "$login" &>/dev/null
	then
		echo "El usuario no existe"
		read -p "Dar a Enter para continuar" 
		return

	fi
		echo "¿Eliminar directorio?"	
		read -p "Si/No" borrar
	if "$borrar" == "Si"
	then
		userdel -r "$login" 2>/dev/null
		if [[$? -eq 0 ]]
		then
			echo "Usuario eliminado, directorio conservado"
		else
			echo "Usuario no eliminado"
		fi
	fi
	read -p "Dar a Enter para regresar"
}

#------------------------------------------------------------------


mostrar_infousuario()
{
	echo "Usuarios disponibles:"
	awk -F: '$3>=1000 && $1!="nobody"{print $1}' /etc/passwd

	read -p "Introduce el usuario: " login

	if ! id "$login" &>/dev/null
	then
		echo "El usuario no existe"
		read -p "Presiona Enter para salir"
		return

		fi
		echo "Informacion del usuario"

		id "$login"
		echo "Last inicio"
		lastlog -u "$login"
		echo "Estado de la cuenta"
		passwd -S "$login" | awk '{print "Usuario:", $1, "| Estado:", $2, "| Ultimo cambio:",$3}'
		echo "Sus grupos"
		groups "$login"
		echo "informacion adicional"
		grep "^$login:" /etc/passwd | awk -F: '{print "Home:", $6, "|shell:",$7}'
		read -p "Dar a Enter para regresar"
}

#------------------------------------------------------------------

alta_masiva()
{
	read -p "Introduce el fichero: " fichero

	if [[! -f "$fchero"]] 
	then
		echo "El fichero no existe"
		read -p "Presiona Enter para salir"
		return
	fi
		echo "Analizando fichero"

		creados=0
		tail -n +2 "$fichero" | while IFS=';' read -r nombre apellido1 apellido2 grupo contrasena
		do
			[[ -z "$nombre" ]] && continue

			login=$(echo "${nombre}.${apellido1}" | tr -d ' ')

			contador=1
			original_login=$login
			while id "&login" &>/dev/null
			do
				login="${original_login}${contador}"
				((contador++))
			done

			if ! gentent group "$grupo"  &>/dev/null
			then
				groupadd "$grupo"
				echo "Grupo creado"

				fi 
					useradd -m -g "$grupo" -c  "$nombre $apellido1 $apellido2" "$login"
					echo "$login:$contrasena" | chapasswd
				if id "$login"
				then
					echo "Usuario creado correctamente"
					((creados++))
				else
					echo "No se creo el usuario"
				fi
			done
		echo "Usuarios creados $creados"
		read -p "Pulsa Enter para regresar"
}

#-----------Menu principal-----------

while true
do
	clear
	echo "1. Crear usuario"
	echo "2. Modificar usuario"
	echo "3. Eliminar"
	echo "4. Mostrar informacion del usuario"
	echo "5. Accion masiva"
	echo "6. Salir"

	read -p "Elige una opcion " opcion


	case $opcion in
		1) crear_usuario;;
		2) modificar_usuario ;;
		3) eliminar_usuario ;;
		4) mostrar_infousuario;;
		5) alta_masiva	 ;;
		6) echo "Salir"; exit ;;
		*) echo "Opcion incorrecta" ;;
	esac

done



