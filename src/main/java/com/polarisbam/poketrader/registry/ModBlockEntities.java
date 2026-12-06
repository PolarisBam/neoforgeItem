package com.polarisbam.poketrader.registry;

import com.polarisbam.poketrader.PoketraderMod;
import com.polarisbam.poketrader.blockentity.TradeStationBlockEntity;
import net.minecraft.core.registries.Registries;
import net.minecraft.world.level.block.entity.BlockEntityType;
import net.neoforged.neoforge.registries.DeferredHolder;
import net.neoforged.neoforge.registries.DeferredRegister;

/**
 * 方块实体类型注册。
 */
public final class ModBlockEntities {

    public static final DeferredRegister<BlockEntityType<?>> BLOCK_ENTITIES =
            DeferredRegister.create(Registries.BLOCK_ENTITY_TYPE, PoketraderMod.MODID);

    public static final DeferredHolder<BlockEntityType<?>, BlockEntityType<TradeStationBlockEntity>> TRADE_STATION =
            BLOCK_ENTITIES.register("trade_station", () -> BlockEntityType.Builder
                    .of(TradeStationBlockEntity::new, ModBlocks.TRADE_STATION.get())
                    .build(null));

    private ModBlockEntities() {
    }
}
