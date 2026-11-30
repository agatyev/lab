# Проект lab

Terraform поднимает 2 Ubuntu ВМ в Proxmox, Ansible их настраивает.

## 1. Proxmox: init.sh

Запустить `init.sh` на Proxmox от root:

Скрипт переписывает apt-источники (Debian + PVE no-subscription), убирает баннер подписки, создаёт пользователя `terraform@pve` и API-токен `lab` с ролью Administrator.

В конце он печатает одну строку:

```
terraform@pve!lab=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

Значение показывается один раз. Нужно скопировать и сохранить.

## 2. Что заполнить в репозитории

### 2.1 `terraform.tfvars`

```bash
cp terraform.tfvars.example terraform.tfvars
```

```hcl
endpoint  = "https://192.168.50.100:8006"                     # IP/адрес Proxmox
api_token = "terraform@pve!lab=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"  # значение из init.sh
```

### 2.2 SSH-ключ

```bash
ssh-keygen -t ed25519
```

Публичный ключ прописывается в `ubuntu-vm.tf`:

```hcl
user_account {
  username = "root"
  keys     = [trimspace(file("~/.ssh/id_ed25519.pub"))]
}
```

### 2.3 Виртуальные машины: `ubuntu-vm.tf`

Для каждой ВМ задаются:

- `name` — имя ВМ (`vm1`, `vm2`).
- `node_name` — имя ноды Proxmox (`lab`).
- `cpu { cores }` — vCPU.
- `memory { dedicated }` — ОЗУ в МБ.
- `disk { size }` — размер диска в ГБ.
- `ip_config -> ipv4 { address, gateway }` — статический IP/маска и шлюз.
- `datastore_id` — `local-lvm` для дисков, `local` для образа.
- `network_device { bridge }` — мост (`vmbr0`).

Сейчас в репозитории две ВМ:

| ВМ | vCPU | RAM | Диски | IP |
| --- | --- | --- | --- | --- |
| vm1 | 2 | 2048 МБ | scsi0 20G + scsi1 20G | 192.168.50.150/24 |
| vm2 | 4 | 4096 МБ | scsi0 20G + scsi1 20G | 192.168.50.151/24 |

Второй диск (`scsi1`) обязателен: Ansible форматирует его в ext4 и монтирует в `/data`.

IP должны быть свободны и из той же подсети, что шлюз.

### 2.4 `ansible/inventory.yml`

```yaml
all:
  hosts:
    vm1:
      ansible_host: 192.168.50.150
      ansible_user: root
    vm2:
      ansible_host: 192.168.50.151
      ansible_user: root
```

Адреса должны совпадать с `ubuntu-vm.tf`.

## 3. Terraform

Нужно установить на машине, с которой запускаем деплой.

Запуск:

```bash
cd lab
terraform init
terraform plan
terraform apply
```

Terraform скачает образ Ubuntu 26.04, создаст ВМ и назначит им свободные vmid (100, 101, ...).

Проверка (подождать 1–2 минуты после apply):

```bash
ssh root@192.168.50.150
```

## 4. Ansible

Установить на машине с Terraform.

Запуск:

```bash
cd lab/ansible
ansible-playbook -i inventory.yml playbook.yml
```

Что делает playbook:

- `setup` — обновляет пакеты, создаёт ext4 на `scsi1`, монтирует второй диск для данных в `/data`.
- `docker` — ставит Docker CE и compose-плагин, `data-root: /data/docker`.

## Примечания

- Если меняешь IP или имя ВМ — правь и `ubuntu-vm.tf`, и `inventory.yml`.
