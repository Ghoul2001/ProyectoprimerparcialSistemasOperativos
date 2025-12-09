#!/bin/bash

# ==================================================

# CREAR CUENTA DE HOSTING (.local + PUERTO 8012)

# Uso: ./crear_cuenta_hosting.sh nombreusuario

# ==================================================


# 1. Validar argumento

if [ -z "$1" ]; then

  echo "Uso correcto: $0 <nombre_usuario>"

  exit 1

fi


USERNAME="$1"


USER_HOME="/home/$USERNAME"

SITE_DIR="$USER_HOME/site"


# BD y usuario de BD diferentes al usuario del sistema

DB_NAME="${USERNAME}_db"

DB_USER="${USERNAME}_dbuser"


# IP y puerto del servidor (FIJOS)

SERVER_IP="172.17.42.125"

HTTP_PORT="8012"


# Contraseñas DIFERENTES

SYS_PASSWORD=$(openssl rand -base64 10)

DB_PASSWORD=$(openssl rand -base64 12)


SITE_URL="http://${USERNAME}.local:${HTTP_PORT}"


echo "🛠 Creando cuenta de hosting para: $USERNAME"


# --------------------------------------------------

# 2. Crear usuario del sistema

# --------------------------------------------------

if id "$USERNAME" &>/dev/null; then

  echo "❌ El usuario ya existe en el sistema. Saliendo."

  exit 1

fi


sudo useradd -m -s /bin/bash "$USERNAME"

echo "$USERNAME:$SYS_PASSWORD" | sudo chpasswd


# --------------------------------------------------

# 3. Crear estructura de directorios

# --------------------------------------------------

echo "📁 Creando estructura: $SITE_DIR ..."

sudo mkdir -p "$SITE_DIR"

sudo chown -R "$USERNAME:$USERNAME" "$USER_HOME"

sudo chmod 755 "$USER_HOME"

sudo chmod 755 "$SITE_DIR"


# --------------------------------------------------

# 4. Crear página web (HTML/PHP) con datos

# --------------------------------------------------

echo "📝 Generando página web..."


sudo tee "$SITE_DIR/index.php" > /dev/null <<EOF

<!DOCTYPE html>

<html lang="es">

<head>

  <meta charset="UTF-8">

  <title>Bienvenido $USERNAME</title>

</head>

<body style="font-family: Arial; background: #f4f4f4; padding:40px;">

  <h1>Bienvenido al Hosting</h1>

  <h2>Datos del usuario</h2>

  <p><b>Usuario sistema/FTP:</b> $USERNAME</p>

  <p><b>Contraseña sistema/FTP:</b> $SYS_PASSWORD</p>

  <p><b>Sitio:</b> <a href="$SITE_URL">$SITE_URL</a></p>


  <h2>Base de datos</h2>

  <p><b>Nombre BD:</b> $DB_NAME</p>

  <p><b>Usuario BD:</b> $DB_USER</p>

  <p><b>Contraseña BD:</b> $DB_PASSWORD</p>


  <h2>Instrucciones</h2>

  <ol>

    <li>Acceder a phpMyAdmin:

      <a href="http://$SERVER_IP:$HTTP_PORT/phpmyadmin">

        http://$SERVER_IP:$HTTP_PORT/phpmyadmin

      </a>

    </li>

    <li>Subir archivos vía FTP a: <code>$SITE_DIR</code></li>

  </ol>

</body>

</html>

EOF


sudo chown "$USERNAME:$USERNAME" "$SITE_DIR/index.php"

sudo chmod 644 "$SITE_DIR/index.php"


# --------------------------------------------------

# 5. Crear Base de Datos y usuario (solo su BD)

# --------------------------------------------------

echo "🗄 Creando base de datos $DB_NAME ..."


sudo mysql -u root -p <<EOF

CREATE DATABASE $DB_NAME;

CREATE USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASSWORD';

GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';

FLUSH PRIVILEGES;

EOF


# --------------------------------------------------

# 6. Archivo de credenciales

# --------------------------------------------------

CRED_FILE="$USER_HOME/credenciales.txt"


sudo tee "$CRED_FILE" > /dev/null <<EOF

===== CREDENCIALES HOSTING =====

Usuario Sistema/FTP : $USERNAME

Contraseña Sistema  : $SYS_PASSWORD


Base de Datos       : $DB_NAME

Usuario BD          : $DB_USER

Contraseña BD       : $DB_PASSWORD


Sitio Web:

$SITE_URL


phpMyAdmin:

http://$SERVER_IP:$HTTP_PORT/phpmyadmin

EOF


sudo chown "$USERNAME:$USERNAME" "$CRED_FILE"

sudo chmod 600 "$CRED_FILE"


# --------------------------------------------------

# 7. Configurar NGINX para usuario.local:8012

# --------------------------------------------------

NGINX_CONF="/etc/nginx/sites-available/${USERNAME}.local"


echo "🌐 Configurando NGINX para ${USERNAME}.local en puerto $HTTP_PORT ..."


sudo tee "$NGINX_CONF" > /dev/null <<EOF

server {

    listen $HTTP_PORT;

    server_name ${USERNAME}.local;


    root /home/${USERNAME}/site;

    index index.php index.html;


    location / {

        try_files \$uri \$uri/ =404;

    }


    location ~ \.php\$ {

        include snippets/fastcgi-php.conf;

        fastcgi_pass unix:/run/php/php8.1-fpm.sock;

    }


    access_log /var/log/nginx/${USERNAME}_access.log;

    error_log  /var/log/nginx/${USERNAME}_error.log;

}

EOF


sudo ln -s "$NGINX_CONF" /etc/nginx/sites-enabled/ 2>/dev/null


echo "🔁 Recargando NGINX..."

sudo nginx -t && sudo systemctl reload nginx


# --------------------------------------------------

# 8. Reiniciar FTP

# --------------------------------------------------

sudo systemctl restart vsftpd


# --------------------------------------------------

# 9. Resumen final

# --------------------------------------------------

echo ""

echo "✅ CUENTA DE HOSTING CREADA EXITOSAMENTE"

echo "========================================="

echo "Usuario Sistema/FTP : $USERNAME"

echo "Contraseña Sistema  : $SYS_PASSWORD"

echo "Base de Datos       : $DB_NAME"

echo "Usuario BD          : $DB_USER"

echo "Contraseña BD       : $DB_PASSWORD"

echo "Sitio Web           : $SITE_URL"

echo "Credenciales en     : $CRED_FILE"

echo "========================================="
