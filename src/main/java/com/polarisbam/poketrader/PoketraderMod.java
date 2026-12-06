package com.polarisbam.poketrader;

import com.mojang.logging.LogUtils;
import com.polarisbam.poketrader.registry.ModBlockEntities;
import com.polarisbam.poketrader.registry.ModBlocks;
import com.polarisbam.poketrader.registry.ModMenus;
import net.minecraft.world.item.CreativeModeTabs;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.Mod;
import net.neoforged.fml.config.ModConfig;
import net.neoforged.neoforge.event.BuildCreativeModeTabContentsEvent;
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
        // 注册表
        ModBlocks.BLOCKS.register(modEventBus);
        ModBlocks.ITEMS.register(modEventBus);
        ModBlockEntities.BLOCK_ENTITIES.register(modEventBus);
        ModMenus.MENUS.register(modEventBus);

        // 创造模式页签
        modEventBus.addListener(this::addCreative);

        // 通用配置
        modContainer.registerConfig(ModConfig.Type.COMMON, PoketraderConfig.SPEC);

        LOGGER.info("[{}] common setup done", MODID);
    }

    private void addCreative(BuildCreativeModeTabContentsEvent event) {
        if (event.getTabKey() == CreativeModeTabs.FUNCTIONAL_BLOCKS) {
            event.accept(ModBlocks.TRADE_STATION_ITEM);
        }
    }
}
