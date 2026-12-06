package com.polarisbam.poketrader.menu;

import com.polarisbam.poketrader.blockentity.TradeStationBlockEntity;
import com.polarisbam.poketrader.registry.ModMenus;
import com.polarisbam.poketrader.util.ItemHandlerContainer;
import net.minecraft.core.BlockPos;
import net.minecraft.network.FriendlyByteBuf;
import net.minecraft.world.Container;
import net.minecraft.world.SimpleContainer;
import net.minecraft.world.entity.player.Inventory;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.inventory.AbstractContainerMenu;
import net.minecraft.world.inventory.ContainerData;
import net.minecraft.world.inventory.ContainerLevelAccess;
import net.minecraft.world.inventory.SimpleContainerData;
import net.minecraft.world.inventory.Slot;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.block.entity.BlockEntity;

/**
 * 交易台界面容器。
 * <p>
 * 槽位布局（容器坐标）：
 * <pre>
 *        [球槽]   [输入]     [输出]
 *         26       62        116        y = 35
 * </pre>
 */
public class TradeStationMenu extends AbstractContainerMenu {

    /** 界面面板尺寸，客户端渲染与槽位坐标都基于这组常量。 */
    public static final int IMAGE_WIDTH = 176;
    public static final int IMAGE_HEIGHT = 166;

    public static final int SLOT_X_BALL = 26;
    public static final int SLOT_X_INPUT = 62;
    public static final int SLOT_X_OUTPUT = 116;
    public static final int SLOT_Y = 35;

    private static final int CONTAINER_SLOTS = TradeStationBlockEntity.SLOT_COUNT;
    private static final int PLAYER_INV_START = CONTAINER_SLOTS;

    private final Container container;
    private final ContainerData data;
    private final ContainerLevelAccess access;
    private final BlockPos pos;

    /** 服务端构造：直接绑定方块实体。 */
    public TradeStationMenu(int containerId, Inventory playerInventory, TradeStationBlockEntity station) {
        this(containerId, playerInventory, station.getBlockPos());
    }

    /** 客户端构造：从附加数据读回方块坐标，再按坐标找回方块实体。 */
    public TradeStationMenu(int containerId, Inventory playerInventory, FriendlyByteBuf buf) {
        this(containerId, playerInventory, buf.readBlockPos());
    }

    private TradeStationMenu(int containerId, Inventory playerInventory, BlockPos pos) {
        super(ModMenus.TRADE_STATION.get(), containerId);
        this.pos = pos;
        this.access = ContainerLevelAccess.create(playerInventory.player.level(), pos);

        BlockEntity blockEntity = playerInventory.player.level().getBlockEntity(pos);
        if (blockEntity instanceof TradeStationBlockEntity station) {
            this.container = new ItemHandlerContainer(station.getInventory(), station::setChanged);
            this.data = station.getData();
        }
        else {
            // 客户端提前清理区块时兜底，保证界面不崩
            this.container = new SimpleContainer(CONTAINER_SLOTS);
            this.data = new SimpleContainerData(2);
        }

        addSlots(playerInventory);
    }

    private void addSlots(Inventory playerInventory) {
        // 交易台自身 3 个槽
        addSlot(new Slot(container, TradeStationBlockEntity.SLOT_BALL, SLOT_X_BALL, SLOT_Y));
        addSlot(new Slot(container, TradeStationBlockEntity.SLOT_INPUT, SLOT_X_INPUT, SLOT_Y));
        addSlot(new Slot(container, TradeStationBlockEntity.SLOT_OUTPUT, SLOT_X_OUTPUT, SLOT_Y) {
            @Override
            public boolean mayPlace(ItemStack stack) {
                // 输出槽禁止手动放入
                return false;
            }
        });

        // 玩家背包 3x9
        for (int row = 0; row < 3; row++) {
            for (int col = 0; col < 9; col++) {
                addSlot(new Slot(playerInventory, 9 + row * 9 + col, 8 + col * 18, 84 + row * 18));
            }
        }
        // 快捷栏
        for (int col = 0; col < 9; col++) {
            addSlot(new Slot(playerInventory, col, 8 + col * 18, 142));
        }
    }

    public ContainerData getData() {
        return data;
    }

    public BlockPos getPos() {
        return pos;
    }

    @Override
    public ItemStack quickMoveStack(Player player, int index) {
        ItemStack result = ItemStack.EMPTY;
        Slot slot = slots.get(index);
        if (!slot.hasItem()) {
            return ItemStack.EMPTY;
        }

        ItemStack stack = slot.getItem();
        result = stack.copy();

        if (index < CONTAINER_SLOTS) {
            // 容器 -> 玩家背包
            if (!moveItemStackTo(stack, PLAYER_INV_START, slots.size(), true)) {
                return ItemStack.EMPTY;
            }
        }
        else {
            // 玩家背包 -> 容器（只允许进输入槽，输出槽 mayPlace 已拦截）
            if (!moveItemStackTo(stack, TradeStationBlockEntity.SLOT_INPUT, TradeStationBlockEntity.SLOT_INPUT + 1, false)) {
                return ItemStack.EMPTY;
            }
        }

        if (stack.isEmpty()) {
            slot.setByPlayer(ItemStack.EMPTY);
        }
        else {
            slot.setChanged();
        }
        return result;
    }

    @Override
    public boolean stillValid(Player player) {
        return stillValid(access, player, com.polarisbam.poketrader.registry.ModBlocks.TRADE_STATION.get());
    }
}
