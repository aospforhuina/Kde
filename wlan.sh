apt update && apt install -y network-manager dnsmasq 

nmtui to connect wlan 
ip a
ip route 
ip route flush table main
nmcli device reapply wlp2s0

nano /etc/network/interfaces 
-- put these lines
root@huina:~# cat /etc/network/interfaces

auto lo
iface lo inet loopback

# iface nic0 inet manual

auto vmbr0
iface vmbr0 inet static
        address 192.168.1.1/24
        bridge-ports none
        bridge-stp off
        bridge-fd 0

        post-up echo 1 > /proc/sys/net/ipv4/ip_forward
        post-up iptables -t nat -A POSTROUTING -s '192.168.1.0/24' -o wlp2s0 -j MASQUERADE
        post-down iptables -t nat -D POSTROUTING -s '192.168.1.0/24' -o wlp2s0 -j MASQUERADE
        post-up systemctl restart dnsmasq


# iface nic1 inet manual


source /etc/network/interfaces.d/*

--------------------

put these lines
root@huina:~# cat /etc/dnsmasq.conf

interface=vmbr0
bind-interfaces
dhcp-range=192.168.1.100,192.168.1.254,255.255.255.0,24h
dhcp-option=option:router,192.168.1.1
dhcp-option=option:dns-server,8.8.8.8,1.1.1.1


after applied those settings..

dnsmasq --test
systemctl enable --now dnsmasq
systemctl status dnsmasq --no-pager


----------------------------------------

nano /etc/systemd/logind.conf
# [Login] 섹션 아래에 아래 항목 추가 또는 주석 해제
# HandleLidSwitch=ignore
# HandleLidSwitchExternalPower=ignore
# HandleLidSwitchDocked=ignore

systemctl restart systemd-logind

-------------------------

adduser ubuntu        
usermod -aG sudo ubuntu
logout 
- log in to ubuntu. 

----------------------------------

sudo cp /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list.d/ubuntu.sources.bak
sudo sed -i 's|http://archive.ubuntu.com/ubuntu|mirror://mirrors.ubuntu.com/mirrors.txt|g' /etc/apt/sources.list.d/ubuntu.sources

sudo nano /etc/apt/sources.list.d/ubuntu.sources

change mirror to.. 

https://mirror.kakao.com/ubuntu

---------

tailscale 

echo 'net.ipv4.ip_forward = 1' | sudo tee -a /etc/sysctl.d/99-tailscale.conf
echo 'net.ipv6.conf.all.forwarding = 1' | sudo tee -a /etc/sysctl.d/99-tailscale.conf
sudo sysctl -p /etc/sysctl.d/99-tailscale.conf


sudo tailscale set --advertise-exit-node
sudo tailscale up

----------------------
nginx 
root@huina:~# cat /etc/nginx/conf.d/ubuntu.conf
server {
    listen 18789 ssl;
    server_name _;

    ssl_certificate /etc/pve/local/pveproxy-ssl.pem;
    ssl_certificate_key /etc/pve/local/pveproxy-ssl.key;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    location / {
        proxy_pass http://192.168.1.189:18789;

        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $http_host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_read_timeout 300s;
        proxy_send_timeout 300s;
    }
}
root@huina:~#




---------
openclaw
ubuntu@ubuntu:~$ openclaw config set gateway.bind lan
openclaw config set gateway.controlUi.allowedOrigins '["https://huina.duckdns.org:18789"]'
openclaw config set gateway.trustedProxies '["192.168.1.1"]'
openclaw gateway restart



ethtool -k wlp2s0 | grep -E "rx-udp-gro-forwarding|rx-gro-list"
ethtool -K wlp2s0 rx-udp-gro-forwarding on
