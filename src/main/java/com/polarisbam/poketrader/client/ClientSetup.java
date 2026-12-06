package com.polarisbam.poketrader.client;

import com.polarisbam.poketrader.PoketraderMod;
import com.polarisbam.poketrader.registry.ModMenus;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.client.event.RegisterMenuScreensEvent;

/**
 * 客户端注册：菜单 -> 界面映射。
 */
@EventBusSubscriber(modid = PoketraderMod.MODID, value = Dist.CLIENT)
public final class ClientSetup {

    @SubscribeEvent
    public static void registerScreens(RegisterMenuScreensEvent event) {
        event.register(ModMenus.TRADE_STATION.get(), TradeStationScreen::new);
    }

    private ClientSetup() {
    }
}
