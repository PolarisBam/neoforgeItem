package com.polarisbam.poketrader;

import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.fml.common.Mod;
import net.neoforged.fml.event.lifecycle.FMLClientSetupEvent;
import net.neoforged.neoforge.client.gui.ConfigurationScreen;
import net.neoforged.neoforge.client.gui.IConfigScreenFactory;

/**
 * 仅客户端逻辑入口，专用服务端不会加载本类。
 */
@Mod(value = PoketraderMod.MODID, dist = Dist.CLIENT)
@EventBusSubscriber(modid = PoketraderMod.MODID, value = Dist.CLIENT)
public class PoketraderModClient {

    public PoketraderModClient(ModContainer container) {
        // 让 NeoForge 为模组配置生成图形化界面
        container.registerExtensionPoint(IConfigScreenFactory.class, ConfigurationScreen::new);
    }

    @SubscribeEvent
    static void onClientSetup(FMLClientSetupEvent event) {
        PoketraderMod.LOGGER.info("[{}] client setup done", PoketraderMod.MODID);
    }
}
