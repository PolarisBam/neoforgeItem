package com.polarisbam.poketrader.registry;

import com.polarisbam.poketrader.PoketraderMod;
import com.polarisbam.poketrader.menu.TradeStationMenu;
import net.minecraft.core.registries.Registries;
import net.minecraft.world.inventory.MenuType;
import net.neoforged.neoforge.common.extensions.IMenuTypeExtension;
import net.neoforged.neoforge.registries.DeferredHolder;
import net.neoforged.neoforge.registries.DeferredRegister;

/**
 * 容器菜单类型注册。
 * <p>
 * 服务端打开时会把方块坐标写进附加数据，客户端用 {@link IMenuTypeExtension} 读回来，
 * 因此必须走 create(...) 而不是 new MenuType<>(...)。
 */
public final class ModMenus {

    public static final DeferredRegister<MenuType<?>> MENUS =
            DeferredRegister.create(Registries.MENU, PoketraderMod.MODID);

    public static final DeferredHolder<MenuType<?>, MenuType<TradeStationMenu>> TRADE_STATION =
            MENUS.register("trade_station", () -> IMenuTypeExtension.create(TradeStationMenu::new));

    private ModMenus() {
    }
}
