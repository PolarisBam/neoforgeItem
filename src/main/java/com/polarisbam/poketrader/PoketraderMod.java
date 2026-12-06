package com.polarisbam.poketrader;

import com.mojang.logging.LogUtils;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.Mod;
import net.neoforged.fml.config.ModConfig;
import org.slf4j.Logger;

/**
 * 模组主入口。
 * <p>
 * 注意：MODID 必须与三处保持一致——
 * {@code gradle.properties} 的 {@code mod_id}、
 * {@code src/main/templates/META-INF/neoforge.mods.toml} 的 {@code modId}、
 * 以及这里的 {@link #MODID} 常量。
 */
@Mod(PoketraderMod.MODID)
public class PoketraderMod {

    public static final String MODID = "poketrader";

    public static final Logger LOGGER = LogUtils.getLogger();

    public PoketraderMod(IEventBus modEventBus, ModContainer modContainer) {
        // 注册表挂载入口：需要时在这里登记各自的 DeferredRegister，
        // 例如 Registry.BLOCKS.register(modEventBus);

        // 通用配置文件（config/<modid>-common.toml）
        modContainer.registerConfig(ModConfig.Type.COMMON, PoketraderConfig.SPEC);

        LOGGER.info("[{}] common setup done", MODID);
    }
}
