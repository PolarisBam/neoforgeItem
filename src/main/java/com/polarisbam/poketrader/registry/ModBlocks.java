package com.polarisbam.poketrader.registry;

import com.polarisbam.poketrader.PoketraderMod;
import com.polarisbam.poketrader.block.TradeStationBlock;
import net.minecraft.world.item.BlockItem;
import net.minecraft.world.level.block.SoundType;
import net.minecraft.world.level.block.state.BlockBehaviour;
import net.minecraft.world.level.material.MapColor;
import net.neoforged.neoforge.registries.DeferredBlock;
import net.neoforged.neoforge.registries.DeferredItem;
import net.neoforged.neoforge.registries.DeferredRegister;

/**
 * 方块与方块物品注册。
 */
public final class ModBlocks {

    public static final DeferredRegister.Blocks BLOCKS = DeferredRegister.createBlocks(PoketraderMod.MODID);
    public static final DeferredRegister.Items ITEMS = DeferredRegister.createItems(PoketraderMod.MODID);

    /**
     * 宝可梦交易台。
     * 强度与音效暂时照搬金属方块，正式版可以换成自己的材质/音效。
     */
    public static final DeferredBlock<TradeStationBlock> TRADE_STATION = BLOCKS.registerBlock(
            "trade_station",
            TradeStationBlock::new,
            BlockBehaviour.Properties.of()
                    .mapColor(MapColor.METAL)
                    .strength(3.5F)
                    .sound(SoundType.METAL)
                    .requiresCorrectToolForDrops()
                    .noOcclusion());

    public static final DeferredItem<BlockItem> TRADE_STATION_ITEM = ITEMS.registerSimpleBlockItem(TRADE_STATION);

    private ModBlocks() {
    }
}
