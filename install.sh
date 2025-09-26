#!/bin/bash

# Unitree RL Gym 自动安装脚本
# 适配 RTX 5070 + CUDA 12.8 环境

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Unitree RL Gym 环境安装脚本 ===${NC}"
echo -e "${BLUE}硬件检测: RTX 5070 + CUDA 12.8${NC}"
echo

# 检查conda是否安装
if ! command -v conda &> /dev/null; then
    echo -e "${RED}错误: 未检测到conda，请先安装Anaconda或Miniconda${NC}"
    exit 1
fi

# 检查NVIDIA驱动
if ! command -v nvidia-smi &> /dev/null; then
    echo -e "${RED}错误: 未检测到NVIDIA驱动${NC}"
    exit 1
fi

echo -e "${GREEN}✓ 系统检查通过${NC}"

# 函数：显示进度
show_progress() {
    echo -e "${YELLOW}>>> $1${NC}"
}

# 1. 创建conda环境
show_progress "创建conda环境: unitree-rl"
if conda env list | grep -q "unitree-rl"; then
    echo -e "${YELLOW}环境已存在，是否重新创建？(y/n)${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        conda env remove -n unitree-rl -y
    else
        echo -e "${BLUE}跳过环境创建${NC}"
    fi
fi

if ! conda env list | grep -q "unitree-rl"; then
    conda env create -f environment.yml
fi

echo -e "${GREEN}✓ 环境创建完成${NC}"

# 激活环境
show_progress "激活环境"
eval "$(conda shell.bash hook)"
conda activate unitree-rl

# 2. 验证PyTorch安装
show_progress "验证PyTorch CUDA安装"
python << 'EOF'
import torch
import sys

print("=== PyTorch 安装验证 ===")
print(f"PyTorch版本: {torch.__version__}")
print(f"CUDA可用: {torch.cuda.is_available()}")

if torch.cuda.is_available():
    print(f"CUDA版本: {torch.version.cuda}")
    print(f"cuDNN版本: {torch.backends.cudnn.version()}")
    print(f"GPU数量: {torch.cuda.device_count()}")
    print(f"GPU名称: {torch.cuda.get_device_name(0)}")
    print(f"GPU内存: {torch.cuda.get_device_properties(0).total_memory / 1024**3:.1f}GB")
    
    # 简单的GPU测试
    try:
        x = torch.randn(100, 100).cuda()
        y = torch.randn(100, 100).cuda()
        z = torch.matmul(x, y)
        print("GPU计算测试: 成功")
    except Exception as e:
        print(f"GPU计算测试失败: {e}")
        sys.exit(1)
else:
    print("错误: CUDA不可用")
    sys.exit(1)

print("=== 验证完成 ===")
EOF

echo -e "${GREEN}✓ PyTorch验证通过${NC}"
exit 0
# --- IGNORE ---
# 3. 安装unitree_rl_gym
show_progress "安装unitree_rl_gym"
pip install -e .

echo -e "${GREEN}✓ unitree_rl_gym安装完成${NC}"

# 4. 下载和安装rsl_rl
show_progress "安装rsl_rl"
if [ ! -d "rsl_rl" ]; then
    git clone https://github.com/leggedrobotics/rsl_rl.git
fi

cd rsl_rl
git checkout v1.0.2
pip install -e .
cd ..

echo -e "${GREEN}✓ rsl_rl安装完成${NC}"

# 5. 性能测试
show_progress "进行性能基准测试"
python << 'EOF'
import torch
import time
import numpy as np

print("=== 性能基准测试 ===")

# GPU内存测试
if torch.cuda.is_available():
    device = torch.device('cuda')
    
    # 测试矩阵运算性能
    sizes = [1000, 2000, 4000]
    for size in sizes:
        try:
            start_time = time.time()
            a = torch.randn(size, size).to(device)
            b = torch.randn(size, size).to(device)
            
            # 矩阵乘法
            torch.cuda.synchronize()
            start = time.time()
            c = torch.matmul(a, b)
            torch.cuda.synchronize()
            end = time.time()
            
            gflops = (2 * size**3) / (end - start) / 1e9
            memory_used = torch.cuda.memory_allocated() / 1024**3
            
            print(f"矩阵大小 {size}x{size}: {gflops:.1f} GFLOPS, 内存使用: {memory_used:.2f}GB")
            
        except RuntimeError as e:
            if "out of memory" in str(e):
                print(f"矩阵大小 {size}x{size}: 显存不足")
                break
            else:
                raise e
        finally:
            torch.cuda.empty_cache()

    # 推荐的训练参数
    total_memory = torch.cuda.get_device_properties(0).total_memory / 1024**3
    recommended_envs = min(4096, int(total_memory * 200))  # 经验公式
    
    print(f"\n=== 推荐配置 ===")
    print(f"总显存: {total_memory:.1f}GB")
    print(f"推荐训练环境数: {recommended_envs}")
    print(f"推荐命令: python legged_gym/scripts/train.py --task=go2 --num_envs={recommended_envs}")

EOF

echo -e "${GREEN}✓ 性能测试完成${NC}"

# 6. Isaac Gym提示
echo
echo -e "${YELLOW}=== 重要提示 ===${NC}"
echo -e "${YELLOW}Isaac Gym需要手动下载和安装:${NC}"
echo -e "${YELLOW}1. 访问: https://developer.nvidia.com/isaac-gym${NC}"
echo -e "${YELLOW}2. 下载Isaac Gym Preview 4${NC}"
echo -e "${YELLOW}3. 解压后执行:${NC}"
echo -e "${YELLOW}   cd isaacgym/python${NC}"
echo -e "${YELLOW}   pip install -e .${NC}"
echo -e "${YELLOW}4. 测试: cd examples && python 1080_balls_of_solitude.py${NC}"
echo

# 7. 完成
echo -e "${GREEN}=== 安装完成! ===${NC}"
echo -e "${GREEN}环境名称: unitree-rl${NC}"
echo -e "${GREEN}激活命令: conda activate unitree-rl${NC}"
echo
echo -e "${BLUE}快速开始测试:${NC}"
echo -e "${BLUE}conda activate unitree-rl${NC}"
echo -e "${BLUE}python legged_gym/scripts/train.py --task=go2 --headless --num_envs=1024${NC}"
echo

# 创建激活脚本
cat > activate_env.sh << 'EOF'
#!/bin/bash
# 快速激活unitree-rl环境的脚本

echo "激活 Unitree RL 环境..."
eval "$(conda shell.bash hook)"
conda activate unitree-rl

echo "环境已激活！"
echo "可用命令:"
echo "  训练: python legged_gym/scripts/train.py --task=go2"
echo "  测试: python legged_gym/scripts/play.py --task=go2"
echo "  GPU状态: nvidia-smi"

# 显示环境信息
python -c "
import torch
if torch.cuda.is_available():
    print(f'GPU: {torch.cuda.get_device_name(0)}')
    print(f'显存: {torch.cuda.get_device_properties(0).total_memory / 1024**3:.1f}GB')
else:
    print('警告: CUDA不可用')
"
EOF

chmod +x activate_env.sh
echo -e "${GREEN}创建了快速激活脚本: ./activate_env.sh${NC}"