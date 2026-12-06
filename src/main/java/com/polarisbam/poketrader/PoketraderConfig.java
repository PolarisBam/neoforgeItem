package com.polarisbam.poketrader;

import net.neoforged.neoforge.common.ModConfigSpec;

/**
 * 通用配置（common）。
 * 生成的配置文件路径：{@code run/config/poketrader-common.toml}
 */
public final class PoketraderConfig {

    private static final ModConfigSpec.Builder BUILDER = new ModConfigSpec.Builder();

    public static final ModConfigSpec.BooleanValue ENABLE_DEBUG_LOG = BUILDER
            .comment("是否输出调试日志")
            .define("enableDebugLog", false);

    public static final ModConfigSpec SPEC = BUILDER.build();

    private PoketraderConfig() {
    }
}
