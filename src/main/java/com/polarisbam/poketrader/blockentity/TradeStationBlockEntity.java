package com.polarisbam.poketrader.blockentity;

import com.polarisbam.poketrader.menu.TradeStationMenu;
import com.polarisbam.poketrader.registry.ModBlockEntities;
import net.minecraft.core.BlockPos;
import net.minecraft.core.HolderLookup;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.network.chat.Component;
import net.minecraft.world.MenuProvider;
import net.minecraft.world.entity.player.Inventory;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.inventory.AbstractContainerMenu;
import net.minecraft.world.inventory.ContainerData;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.entity.BlockEntity;
import net.minecraft.world.level.block.state.BlockState;
import net.neoforged.neoforge.items.ItemStackHandler;
import org.jetbrains.annotations.Nullable;

/**
 * 交易台方块实体：持有槽位、交易进度，并在服务端驱动交易。
 * <p>
 * 槽位约定：
 * <ul>
 *   <li>0 —— 宝可梦球槽（只允许玩家界面放入，漏斗禁止自动输入）</li>
 *   <li>1 —— 消耗品输入槽</li>
 *   <li>2 —— 产物输出槽（允许漏斗抽取）</li>
 * </ul>
 */
public class TradeStationBlockEntity extends BlockEntity implements MenuProvider {

    public static final int SLOT_BALL = 0;
    public static final int SLOT_INPUT = 1;
    public static final int SLOT_OUTPUT = 2;
    public static final int SLOT_COUNT = 3;

    /** 单次交易所需 tick，后续可从配置文件读取。 */
    public static final int DEFAULT_TRADE_TICKS = 100;

    /** 客户端同步用的数据索引。 */
    public static final int DATA_PROGRESS = 0;
    public static final int DATA_MAX_PROGRESS = 1;

    private final ItemStackHandler inventory = new ItemStackHandler(SLOT_COUNT) {
        @Override
        protected void onContentsChanged(int slot) {
            setChanged();
        }

        @Override
        public boolean isItemValid(int slot, ItemStack stack) {
            // 输出槽不接受外部插入；宝可梦球槽只允许玩家手动放置
            return slot != SLOT_OUTPUT;
        }

        @Override
        public int getSlotLimit(int slot) {
            return 64;
        }
    };

    private int progress = 0;
    private int maxProgress = DEFAULT_TRADE_TICKS;

    private final ContainerData data = new ContainerData() {
        @Override
        public int get(int index) {
            return switch (index) {
                case DATA_PROGRESS -> progress;
                case DATA_MAX_PROGRESS -> maxProgress;
                default -> 0;
            };
        }

        @Override
        public void set(int index, int value) {
            switch (index) {
                case DATA_PROGRESS -> progress = value;
                case DATA_MAX_PROGRESS -> maxProgress = value;
                default -> {
                }
            }
        }

        @Override
        public int getCount() {
            return 2;
        }
    };

    public TradeStationBlockEntity(BlockPos pos, BlockState state) {
        super(ModBlockEntities.TRADE_STATION.get(), pos, state);
    }

    // ------------------------------------------------------------------ 槽位

    public ItemStackHandler getInventory() {
        return inventory;
    }

    public ContainerData getData() {
        return data;
    }

    public boolean isOutputFull() {
        ItemStack output = inventory.getStackInSlot(SLOT_OUTPUT);
        return !output.isEmpty() && output.getCount() >= output.getMaxStackSize();
    }

    // ------------------------------------------------------------------ tick

    /**
     * 服务端每 tick 调用。交易逻辑分三层：
     * <ol>
     *   <li>条件校验：球槽有效 + 配方存在 + 输入量足够</li>
     *   <li>推进进度</li>
     *   <li>进度满：扣输入、按权重掷结果、写入输出槽</li>
     * </ol>
     * 目前处于骨架阶段，条件校验与产出都留给配方层实现。
     */
    public static void serverTick(Level level, BlockPos pos, BlockState state, TradeStationBlockEntity station) {
        // TODO 接入配方层：球槽里的宝可梦 -> 对应的交互配方
        // TODO 输入不足 / 输出槽满 时把 progress 归零并保持待机
    }

    // ------------------------------------------------------------------ 持久化

    @Override
    protected void saveAdditional(CompoundTag tag, HolderLookup.Provider registries) {
        super.saveAdditional(tag, registries);
        tag.put("Inventory", inventory.serializeNBT(registries));
        tag.putInt("Progress", progress);
        tag.putInt("MaxProgress", maxProgress);
    }

    @Override
    protected void loadAdditional(CompoundTag tag, HolderLookup.Provider registries) {
        super.loadAdditional(tag, registries);
        if (tag.contains("Inventory")) {
            inventory.deserializeNBT(registries, tag.getCompound("Inventory"));
        }
        progress = tag.getInt("Progress");
        if (tag.contains("MaxProgress")) {
            maxProgress = tag.getInt("MaxProgress");
        }
    }

    // ------------------------------------------------------------------ MenuProvider

    @Override
    public Component getDisplayName() {
        return Component.translatable("block.poketrader.trade_station");
    }

    @Nullable
    @Override
    public AbstractContainerMenu createMenu(int containerId, Inventory playerInventory, Player player) {
        return new TradeStationMenu(containerId, playerInventory, this);
    }
}
