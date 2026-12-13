# Terraform Docker Module Library

用 Terraform 管理本地 Docker 资源，演示**可复用模块库**的设计方法：模块接口隔离、依赖倒置、实例独立性。

项目包含两个可复用模块，并通过根模块组合使用，验证「一次编写、多处复用」在真实资源上的效果。

---

## 项目背景

直接在每个环境里重复写 `docker_container`、`docker_network` 资源，会带来两个问题：

1. **配置漂移**：每个地方各写一遍，端口、网络、标签逐渐不一致。
2. **无法组合**：网络和容器强耦合在一起，换一个网络就要复制整段代码。

本项目的做法是把这两类资源拆成独立模块，通过网络 ID 解耦，再由根模块按需组装。这是 Terraform 模块库的标准实践，也是平台工程中「基础设施供给标准化」的最小可用形态。

---

## 架构

```text
┌─────────────────────────────────────────────┐
│  Root Module (main.tf)                       │
│                                              │
│  ┌──────────────────┐                        │
│  │ docker-network   │  创建一次               │
│  │ (bridge network) │                        │
│  └────────┬─────────┘                        │
│           │ network_id                       │
│     ┌─────┴──────┐                           │
│     ▼            ▼                           │
│  ┌─────────┐  ┌─────────┐                    │
│  │ nginx   │  │ nginx   │  同一个模块调用两次  │
│  │ :8081   │  │ :8082   │  参数不同，实例独立  │
│  └─────────┘  └─────────┘                    │
└─────────────────────────────────────────────┘
```

**关键设计**：`nginx-service` 模块不自己创建网络，而是接收 `network_id` 作为输入。这样同一个模块可以挂到任何符合接口的网络下，模块本身对网络实现无感知。

---

## 目录结构

```text
terraform-docker-demo/
├── main.tf                    # 根模块：组合两个模块
├── variables.tf               # environment 变量
├── outputs.tf                 # 暴露服务 URL 和网络 ID
├── demo.tftest.hcl            # 自动化测试
└── modules/
    ├── docker-network/        # 网络模块
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── nginx-service/         # 服务模块
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

---

## 快速开始

### 前置条件

- Terraform >= 1.5.0
- Docker 已安装并运行（Ubuntu 24.04：`sudo apt install docker.io`）
- 当前用户在 `docker` 组内（`sudo usermod -aG docker $USER`，重新登录生效）

### 运行

```bash
git clone <your-repo-url> terraform-docker-demo
cd terraform-docker-demo

terraform init
terraform plan
terraform apply
```

`apply` 完成后会输出：

```text
Outputs:

network_id    = "..."
service_1_url = "http://localhost:8081"
service_2_url = "http://localhost:8082"
```

### 验证

```bash
curl http://localhost:8081
# <h1>Service 1 - from module!</h1>

curl http://localhost:8082
# <h1>Service 2 - same module, different params!</h1>
```

两个 URL 返回不同内容，证明同一个模块被成功实例化了两次。

### 清理

```bash
terraform destroy
```

---

## 模块说明

### `docker-network`

创建一个 Docker bridge 网络。

**输入**

| 变量 | 类型 | 必填 | 默认值 | 说明 |
|---|---|---|---|---|
| `network_name` | `string` | 是 | — | 网络名称，不能为空 |
| `subnet` | `string` | 否 | `172.28.0.0/16` | 网络 CIDR 段 |

**输出**

| 输出 | 说明 |
|---|---|
| `network_id` | 网络 ID，供其他模块引用 |
| `network_name` | 网络名称 |

---

### `nginx-service`

在指定网络中启动一个 nginx 容器，暴露到宿主机端口，并注入自定义首页。

**输入**

| 变量 | 类型 | 必填 | 默认值 | 说明 |
|---|---|---|---|---|
| `service_name` | `string` | 是 | — | 服务逻辑名，写入标签 |
| `container_name` | `string` | 是 | — | 容器名 |
| `network_id` | `string` | 是 | — | 容器加入的网络 ID |
| `external_port` | `number` | 否 | `8080` | 宿主机端口，校验范围 1024–65535 |
| `index_content` | `string` | 否 | 默认 HTML | 注入到 `index.html` 的内容 |
| `environment` | `string` | 否 | `dev` | 环境名，校验只能是 `dev`/`staging`/`prod` |

**输出**

| 输出 | 说明 |
|---|---|
| `container_id` | 容器 ID |
| `container_name` | 容器名 |
| `external_port` | 暴露的宿主机端口 |
| `url` | 访问地址，如 `http://localhost:8081` |

---

## 设计决策

### 1. 依赖倒置

`nginx-service` 不创建网络，只接收 `network_id`。这是为了：

- **可组合**：同一模块可以接入任意网络（bridge、overlay、自定义子网）；
- **可测试**：测试时可以传入一个最小网络，不需要拉起完整拓扑；
- **单一职责**：服务模块只关心容器如何运行，不关心网络如何创建。

### 2. 模块实例独立

根模块两次调用 `nginx-service`，参数不同，Terraform 会为每个调用生成独立的资源地址：

```text
module.web_service_1.docker_container.nginx
module.web_service_2.docker_container.nginx
```

修改 `web_service_1` 的 `index_content` 后执行 `terraform plan`，只会计划变更 `module.web_service_1`，`web_service_2` 和网络完全不受影响。

### 3. 输入校验前置

`environment` 和 `external_port` 都加了 `validation` 块，非法值在 `plan` 阶段就会被拦截，而不是等到 `apply` 时才报错。

### 4. Provider 来源显式声明

每个模块都显式声明：

```hcl
required_providers {
  docker = {
    source = "kreuzwerker/docker"
  }
}
```

避免 Terraform 在子模块中回退到已归档的 `hashicorp/docker`。

---

## 测试

项目包含 `demo.tftest.hcl`，断言两个服务的 URL 与预期一致：

```bash
terraform test
```

预期输出：

```text
Success! 1 passed, 0 failed.
```

测试会自动 `apply`、断言、再 `destroy`，不留下残留资源。

