#!/bin/sh
clear
afficher_menu() {
    clear
    echo "=============================="
    echo "       MENU PRINCIPAL         "
    echo "=============================="
    echo "1. Gestion sécurité Fail2ban"
    echo "   - Etat des prisons"
    echo "   - Debannir une adresse IP"
    echo "2. Gestion de certificat "
    echo "   - Certificats Clients"
    echo "   - Autorité Certification   "
    echo "3. Utilitaires"
    echo "   - Voir les ports à l'écoute"
    echo "   - Voir direct /var/log/messages"
    echo "   - Voir direct /var/log/fail2ban.log"
    echo "4. Configuration Serveur"
    echo "   - config IP/port exterieure Box"
    echo "   - config port Serveur"
    echo "   - login administrateur"
    echo "   - gestion reseau local (/etc/openvpn/server/server.conf')"
    echo "   - Surveillance Mqtt (login serveur)"
    echo "5. Quitter"
    }

afficher_mfail2ban() {
    clear
    echo "=============================="
    echo "       Gestion Fail2ban       "
    echo "=============================="
    echo "1. Liste des prisons"
    echo "2. Etat des prisons"
    echo "3. Debannir une adresse IP"
    echo "4. Retour"
    }
afficher_certificats() {
    clear
    echo "=============================="
    echo "       Gestion Certificats    "
    echo "=============================="
    echo "1. Liste des certificats existants"
    echo "2. Creation Certificats"
    echo "3. Revocation Certificats"
    echo "4. Reset Autorite Certification"
    echo "5. Retour"
    }
afficher_utilitaires() {
    clear
    echo "=============================="
    echo "       Utilitaires            "
    echo "=============================="
    echo "1. Voir Port à l écoute"
    echo "2. Voir en direct /var/log/messages"
    echo "3. Voir en direct /var/log/fail2ban.log"
    echo "4. Retour"
    }
afficher_configuration() {
    clear
    echo "=============================="
    echo "       Gestion Serveur        "
    echo "=============================="
    echo "1. Configuration IP/port exterieur BOX"
    echo "2. Configuration port serveur"
    echo "3. Configuration reseau local"
    echo "4. Login administration serveur"
    echo "5. Configuration MQTT"
    echo "6. Retour"
    }

# Boucle principale
while true; do
    afficher_menu
    read -p "Faites votre choix [1-5] : " choix

    case $choix in
        1)
            clear
            while true; do
            afficher_mfail2ban
            read -p "Faites votre choix [1-4] :" choixmenu

            case $choixmenu in
                1) 
                  echo "Liste des prisons de Fail2ban"
                  fail2ban-client status
                  read -p "Appuyez sur Entrée pour continuer..."
                ;;
                2) 
                   echo "liste des adresses IP bannies par Fail2ban"
                    fail2ban-client status | grep "Jail list" | sed -E 's/^[^:]*:[ \t]*//' | tr ',' '\n' | while read jail; do
                    echo "=== Prison : $jail ==="
                    sudo fail2ban-client status "$jail"
                    done
                    read -p "Appuyez sur Entrée pour continuer..."
                ;;
                3)
                    echo "liste des adresses IP bannies par Fail2ban"
                    fail2ban-client status | grep "Jail list" | sed -E 's/^[^:]*:[ \t]*//' | tr ',' '\n' | while read jail; do
                    echo "=== Prison : $jail ==="
                    sudo fail2ban-client status "$jail" | grep "Banned IP list"
                    done
                    read -p "entrer l'adresse IP à liberer" ipaddress
                    fail2ban-client uban $ipaddress
                    read -p "Appuyer sur la touche entrée ... "
                 ;;
                4)
                    break
                 ;;
            esac
	        done
	    ;;
       2)
            clear
            sudo su
            while true; do
            afficher_certificats
            read -p "Faites votre choix [1-5]" choixcertif
            case $choixcertif in
                1)
                    echo "Liste des certificats existants"
                    cd /etc/openvpn
                    ls *.ovpn
                ;;
                2)
                    echo "Liste des certificats existants"
                    cd /etc/openvpn
                    ls *.ovpn
                    echo "Creation d'un certificat"
                    read -p "Donner un nom pour le certicat (sans .ovpn): " certifname
                    read -s -p "Donner le mot de passe de l authorite de certification: " authcertif
                    echo
                    if openssl rsa -in /etc/easy-rsa/pki/private/ca.key -passin "pass:$authcertif" -noout 2>/dev/null; then
                    echo "-> Mot de passe de la CA correct !"
                    else
                    echo "-> Erreur : Mot de passe de l'autorité de certification incorrect !"
                    read -p "Appuyez sur Entrée ..."
                    exit 0
                    fi
                    read -p "Entrer l'adresse IP Exterieure de la box [a.b.c.d]: " ipbox
                    read -p "Entrer le port Exterieur de la box pour le VPN: " portext
                    #generation des clés pour le certificat dans /etc/easy-rsa/pki issued et private
                    cd /etc/easy-rsa
                    echo "yes"| ./easyrsa gen-req "$certifname" nopass
                    echo "yes" | ./easyrsa --passin="pass:$authcertif" sign-req client "$certifname"
                    #creation du profil dans cd /etc/openvpn
{
cat <<EOF
client
dev tun
proto udp
# IP exterieure de la box et port entre
remote ${ipbox} ${portext}
resolv-retry infinite
nobind
persist-key
persist-tun
remote-cert-tls server
auth-nocache
data-ciphers AES-256-GCM:AES-128-GCM
verb 3
<ca>
EOF
cat /etc/easy-rsa/pki/ca.crt
cat <<EOF
</ca>
<cert>
EOF
cat "/etc/easy-rsa/pki/issued/${certifname}.crt"
cat <<EOF
</cert>
<key>
EOF
cat "/etc/easy-rsa/pki/private/${certifname}.key"
cat <<EOF
</key>
<tls-crypt>
EOF
cat /etc/openvpn/ta.key
cat <<EOF
</tls-crypt>
EOF
} >"/etc/openvpn/${certifname}.ovpn"
echo "Recuperer votre certificat dans : /etc/openvpn"
read -p "Appuyer sur Entrée pour continuer ..."
exit 0
                ;;
                3)
                   echo "Liste des certificats existants"
                    cd /etc/openvpn
                    ls *.ovpn
                    read -p "Donner un nom (sans .ovpn) pour le certicat à revoquer: " certifname
                    read -s -p "Donner le mot de passe de l authorite de certification: " authcertif
                    echo
                    if openssl rsa -in /etc/easy-rsa/pki/private/ca.key -passin "pass:$authcertif" -noout 2>/dev/null; then
                    echo "-> Mot de passe de la CA correct !"
                    else
                    echo "-> Erreur : Mot de passe de l'autorité de certification incorrect !"
                    read -p "Appuyez sur Entrée ..."
                    exit 0
                    fi
                    cd /etc/easy-rsa
                    ./easyrsa --batch --passin="pass:$authcertif" revoke "$certifname"
                    ./easyrsa --batch --passin="pass:$authcertif" gen-crl
                    rm /etc/openvpn/"$certifname".ovpn
                    read -p "Appuyez sur Entrée pour continuer..."
                ;;
                4)
                    echo "Reset Autorite Certification"
                    ;;
                5)
                   break
             ;;
              esac
              done
        ;;
        3)
            clear
            while true; do
            afficher_utilitaires
            read -p "Faites votre choix [1-4]" choixutil
            case $choixutil in
                1)
                    netstat -tuln
                    read -p "Appuyez sur Entrée pour continuer..."
                ;;
                2)
                    tail -f /var/log/messages
                ;;
                3)
                    tail -f /var/log/fail2ban.log
                ;;
                4)
                   break
                    ;;
              esac
              done
         ;;
        4)
            clear
            while true; do
            afficher_configuration
            read -p "Faites votre choix [1-6] :" config          
            case $config in
                1)
                   echo "Configuration IP/port exterieur BOX"
                ;;
                2)
                   echo " Configuration port serveur"
                ;;
                3)
                   echo "Configuration reseau local"
                ;;
                4) 
                   echo "Login administration serveur"
                ;;
                5) 
                   echo "Configuration MQTT" 
                ;;
                6)
                   break
                ;;
            esac
            done
        ;;
        5)
           exit 0
          ;;
            
    esac
done
