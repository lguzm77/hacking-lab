# Two images from one base: the attacker box and the target hosts.
FROM alpine:3.24.4 AS attacker
RUN apk add --no-cache nmap nmap-scripts nmap-nselibs
WORKDIR /scans
CMD ["sleep", "infinity"]

FROM alpine:3.24.4 AS target
RUN apk add --no-cache \
      busybox-extras iptables net-snmp nginx openssh samba vsftpd \
 && ssh-keygen -A \
 && adduser -D admin && echo 'admin:admin' | chpasswd
COPY targets/ /lab/
ENTRYPOINT ["/lab/start.sh"]
