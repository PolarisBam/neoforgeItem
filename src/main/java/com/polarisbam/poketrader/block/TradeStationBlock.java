package com.polarisbam.poketrader.block;

import com.mojang.serialization.MapCodec;
import com.polarisbam.poketrader.blockentity.TradeStationBlockEntity;
import com.polarisbam.poketrader.registry.ModBlockEntities;
import net.minecraft.core.BlockPos;
import net.minecraft.network.chat.Component;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.SimpleMenuProvider;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.BaseEntityBlock;
import net.minecraft.world.level.block.RenderShape;
import net.minecraft.world.level.block.entity.BlockEntity;
import net.minecraft.world.level.block.entity.BlockEntityTicker;
import net.minecraft.world.level.block.entity.BlockEntityType;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.BlockHitResult;
import org.jetbrains.annotations.Nullable;

/**
 * 宝可梦交易台方块。
 * <p>
 * 右键打开交易界面；逻辑本体放在 {@link TradeStationBlockEntity}。
 */
public class TradeStationBlock extends BaseEntityBlock {

    public static final MapCodec<TradeStationBlock> CODEC = simpleCodec(TradeStationBlock::new);

    public TradeStationBlock(Properties properties) {
        super(properties);
    }

    @Override
    protected MapCodec<? extends BaseEntityBlock> codec() {
        return CODEC;
    }

    @Override
    public RenderShape getRenderShape(BlockState state) {
        // 使用普通方块模型渲染，不额外渲染方块实体
        return RenderShape.MODEL;
    }

    @Nullable
    @Override
    public BlockEntity newBlockEntity(BlockPos pos, BlockState state) {
        return new TradeStationBlockEntity(pos, state);
    }

    @Nullable
    @Override
    public <T extends BlockEntity> BlockEntityTicker<T> getTicker(Level level, BlockState state, BlockEntityType<T> type) {
        // 交易计时只在服务端推进
        if (level.isClientSide()) {
            return null;
        }
        return createTickerHelper(type, ModBlockEntities.TRADE_STATION.get(), TradeStationBlockEntity::serverTick);
    }

    @Override
    protected InteractionResult useWithoutItem(BlockState state, Level level, BlockPos pos, Player player, BlockHitResult hitResult) {
        if (level.isClientSide()) {
            return InteractionResult.SUCCESS;
        }
        BlockEntity blockEntity = level.getBlockEntity(pos);
        if (blockEntity instanceof TradeStationBlockEntity station) {
            player.openMenu(new SimpleMenuProvider(
                    station,
                    Component.translatable("block.poketrader.trade_station")),
                    pos);
        }
        return InteractionResult.CONSUME;
    }
}
