# Unitree RL Gym 环境配置指南

## 硬件配置分析

**检测到的硬件信息：**
- GPU: NVIDIA GeForce RTX 5070 (12GB VRAM)
- CUDA Driver: 570.133.07 (支持 CUDA 12.8)
- CUDA Toolkit: 12.0.140

## 快速安装

### 方法1: 使用environment.yml（推荐）

```bash
# 使用提供的environment.yml创建环境
conda env create -f environment.yml

# 激活环境
conda activate unitree-rl
```

### 方法2: 手动创建环境

```bash
# 创建Python 3.8环境
conda create -n unitree-rl python=3.8 -y

# 激活环境
conda activate unitree-rl

# 安装PyTorch (针对您的CUDA 12.8驱动优化)
conda install pytorch==2.3.1 torchvision==0.18.1 torchaudio==2.3.1 pytorch-cuda=12.1 -c pytorch -c nvidia -y
```

## 安装步骤

### 1. 环境创建
```bash
conda env create -f environment.yml
conda activate unitree-rl
```

### 2. 验证PyTorch CUDA安装
```bash
python -c "import torch; print(f'PyTorch版本: {torch.__version__}'); print(f'CUDA可用: {torch.cuda.is_available()}'); print(f'CUDA版本: {torch.version.cuda}'); print(f'GPU数量: {torch.cuda.device_count()}'); print(f'GPU名称: {torch.cuda.get_device_name(0) if torch.cuda.is_available() else \"无GPU\"}')"
```

### 3. 安装Isaac Gym
```bash
# 下载Isaac Gym (需要NVIDIA开发者账户)
# 从 https://developer.nvidia.com/isaac-gym 下载 isaacgym 包
# 解压后进入python目录安装
cd path/to/isaacgym/python
pip install -e .

# 测试安装
cd examples
python 1080_balls_of_solitude.py
```

### 4. 安装rsl_rl
```bash
git clone https://github.com/leggedrobotics/rsl_rl.git
cd rsl_rl
git checkout v1.0.2
pip install -e .
```

### 5. 安装unitree_rl_gym
```bash
cd path/to/unitree_rl_gym
pip install -e .
```

### 6. 可选：安装unitree_sdk2py (用于真实机器人部署)
```bash
git clone https://github.com/unitreerobotics/unitree_sdk2_python.git
cd unitree_sdk2_python
pip install -e .
```

## 配置优化

### 针对RTX 5070的性能优化
```bash
# 设置CUDA环境变量（添加到~/.bashrc）
export CUDA_VISIBLE_DEVICES=0
export TORCH_CUDA_ARCH_LIST="8.9"  # RTX 5070 Compute Capability
export CUDA_LAUNCH_BLOCKING=0      # 提高性能
```

### 内存优化设置
```python
# 在训练脚本中添加
import torch
torch.backends.cudnn.benchmark = True  # 对于固定输入大小的网络
torch.backends.cudnn.deterministic = False  # 提高性能但牺牲确定性
```

## 测试安装

### 测试GPU加速
```bash
python -c "
import torch
print('=== GPU测试 ===')
if torch.cuda.is_available():
    print(f'GPU: {torch.cuda.get_device_name(0)}')
    print(f'显存: {torch.cuda.get_device_properties(0).total_memory / 1024**3:.1f}GB')
    
    # 创建测试张量
    x = torch.randn(1000, 1000).cuda()
    y = torch.randn(1000, 1000).cuda()
    z = torch.matmul(x, y)
    print('GPU矩阵运算测试: 成功')
else:
    print('错误: CUDA不可用')
"
```

### 测试训练环境
```bash
cd unitree_rl_gym
python legged_gym/scripts/train.py --task=go2 --headless --num_envs=1024
```

## 故障排除

### 常见问题

1. **CUDA版本不匹配**
   - 确认驱动版本支持所需CUDA版本
   - 使用`nvidia-smi`检查驱动支持的最大CUDA版本

2. **显存不足**
   - 减少`--num_envs`参数
   - 使用`torch.cuda.empty_cache()`清理显存

3. **Isaac Gym安装失败**
   - 确保已安装所有系统依赖
   - 检查Python版本兼容性

### 性能基准

**RTX 5070 预期性能：**
- 训练环境数: 2048-4096 (取决于机器人模型复杂度)
- 训练速度: ~100-200 FPS
- 显存使用: 8-10GB (满负载)

## 环境管理

```bash
# 查看环境
conda info --envs

# 导出环境
conda env export > my_environment.yml

# 删除环境
conda env remove -n unitree-rl

# 更新环境
conda env update -f environment.yml
```

## 版本兼容性

| 组件 | 版本 | 兼容性 |
|------|------|--------|
| Python | 3.8 | ✅ 推荐 |
| PyTorch | 2.3.1 | ✅ 最新稳定 |
| CUDA | 12.1 | ✅ 兼容您的驱动 |
| Isaac Gym | Preview 4 | ✅ 支持 |

## 联系与支持

如果遇到问题，请检查：
1. 硬件兼容性
2. 驱动版本
3. 依赖包版本
4. 官方文档和GitHub Issues
