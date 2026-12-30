#!/bin/sh
clear
afficher_menu() {
    clear
    echo "=============================="
    echo "       MENU PRINCIPAL         "
    echo "=============================="
    echo "a. Liste des certificats"
    echo "b. Creation de certificat "
    echo "c. Revoquation de certificat "
    echo "d. liste des prisons Fail2ban"
    echo "e. Etat des prisons "
    echo "f. Debannir une IP "
    echo "g. Port à l'écoute "
    echo "h. Voir direct /var/log/messages"
    echo "i. Voir direct /var/log/fail2ban.log"
    echo "j. Quitter"
    }

# Boucle principale
while true; do
    afficher_menu
    read -p "Faites votre choix [0-9] : " choix

    case $choix in
        a)
            echo "Liste des certificats existants dans /etc/openvpn "
            cd /etc/openvpn
            ls *.ovpn  
            read -p "Appuyez sur Entrée pour continuer..."
            ;;
        b)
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
        c)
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
        d)
            echo "Liste des prisons de Fail2ban"
            fail2ban-client status
            read -p "Appuyez sur Entrée pour continuer..."
            ;;
        e)
            echo "Etat des prisons Fail2ban"
            fail2ban-client status | grep "Jail list" | sed -E 's/^[^:]*:[ \t]*//' | tr ',' '\n' | while read jail; do
            echo "=== Prison : $jail ==="
            sudo fail2ban-client status "$jail"
            done
            read -p "entrer l'adresse IP à liberer :" ipaddress
            if [ -n "$ipaddress" ]; then
            fail2ban-client unban $ipaddress
            fi
            read -p "Appuyer sur la touche entrée ... "
            ;;
         f)
            echo "liste des adresses IP bannies par Fail2ban"
            fail2ban-client status | grep "Jail list" | sed -E 's/^[^:]*:[ \t]*//' | tr ',' '\n' | while read jail; do
            echo "=== Prison : $jail ==="
            sudo fail2ban-client status "$jail" | grep "Banned IP list"
            done
            read -p "entrer l'adresse IP à liberer :" ipaddress
            if [ -n "$ipaddress" ]; then
            fail2ban-client unban $ipaddress
            fi
            read -p "Appuyer sur la touche entrée ... "
            ;;
         g)
            netstat -tuln
            read -p "Appuyez sur Entrée pour continuer..."
            ;;
         h)
            tail -f /var/log/messages
            ;;
         i)
           tail -f /var/log/fail2ban.log
           ;;
         j)
           exit 0
          ;;
    esac
done
