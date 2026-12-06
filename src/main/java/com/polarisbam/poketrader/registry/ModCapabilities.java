package com.polarisbam.poketrader.registry;

import com.polarisbam.poketrader.PoketraderMod;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.capabilities.Capabilities;
import net.neoforged.neoforge.capabilities.RegisterCapabilitiesEvent;

/**
 * 能力注册。
 * <p>
 * 交易台的物品容器对外暴露 {@link Capabilities.ItemHandler#BLOCK}，
 * 漏斗/管道可以从输出槽抽取产物。
 */
@EventBusSubscriber(modid = PoketraderMod.MODID)
public final class ModCapabilities {

    @SubscribeEvent
    public static void register(RegisterCapabilitiesEvent event) {
        event.registerBlockEntity(
                Capabilities.ItemHandler.BLOCK,
                ModBlockEntities.TRADE_STATION.get(),
                (blockEntity, side) -> blockEntity.getInventory());
    }

    private ModCapabilities() {
    }
}
