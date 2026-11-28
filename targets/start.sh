#!/bin/sh
# Starts the services for one lab host. The role is the container's command.
set -eu

case "${1:?usage: start.sh web|files|legacy|firewall}" in
  web)
    cp /lab/nginx.conf /etc/nginx/http.d/default.conf
    mkdir -p /srv/www/backup
    echo '<h1>Acme Corp intranet</h1>' > /srv/www/index.html
    printf 'User-agent: *\nDisallow: /admin/\nDisallow: /backup/\n' > /srv/www/robots.txt
    echo 'db_password=hunter2' > /srv/www/backup/config.old
    exec nginx -g 'daemon off;'
    ;;
  files)
    mkdir -p /srv/ftp/pub /srv/share
    echo 'Welcome to the Acme FTP server' > /srv/ftp/pub/README
    echo 'quarterly numbers' > /srv/share/finance.txt
    chmod -R a+rX /srv/ftp /srv/share
    smbd --foreground --no-process-group --configfile=/lab/smb.conf &
    exec vsftpd /lab/vsftpd.conf
    ;;
  legacy)
    snmpd -f -Lo -C -c /lab/snmpd.conf udp:161 &
    /usr/sbin/sshd -p 2222
    exec telnetd -F -p 23 -l /bin/login
    ;;
  firewall)
    # Default deny, so most ports read "filtered". 22 and 80 have listeners
    # ("open"); 443 is allowed but nothing listens ("closed").
    iptables -P INPUT DROP
    iptables -A INPUT -i lo -j ACCEPT
    iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
    iptables -A INPUT -p icmp -j ACCEPT
    iptables -A INPUT -p tcp -m multiport --dports 22,80,443 -j ACCEPT
    mkdir -p /srv/www
    echo '<h1>Nothing to see here</h1>' > /srv/www/index.html
    /usr/sbin/sshd
    exec httpd -f -p 80 -h /srv/www
    ;;
  *)
    echo "unknown role: $1" >&2
    exit 64
    ;;
esac
