import math

N = 4096  # 严格 4096 点深度
max_val = 4095  # 12 位无符号上限 (2^12 - 1)

# 使用 ASCII 编码写入，跨平台兼容并防止 Vivado 解析报错
with open("sin_rom.coe", "w", encoding="ascii") as f:
  f.write("memory_initialization_radix=10;\n")
  f.write("memory_initialization_vector=\n")

  for i in range(N):
    # 计算当前点的弧度 (0 ~ 2*pi)
    theta = 2.0 * math.pi * i / N
    # 映射到 0 ~ 4095，中心点为 2048
    val = round(2047.5 * math.sin(theta) + 2047.5)
    # 限制边界
    val = max(0, min(max_val, val))

    if i == N - 1:
      f.write(f"{val};\n")
    else:
      f.write(f"{val},\n")

print("4096 点完整正弦波 sin_rom.coe 生成成功！")