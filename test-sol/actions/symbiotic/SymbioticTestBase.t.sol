// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import { IERC20 } from "../../../contracts/interfaces/token/IERC20.sol";
import { IERC4626 } from "../../../contracts/interfaces/token/IERC4626.sol";
import {
    ISymbioticVaultV2
} from "../../../contracts/interfaces/protocols/symbiotic/ISymbioticVaultV2.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../../contracts/interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";
import {
    SymbioticRequestRedeem
} from "../../../contracts/actions/symbiotic/SymbioticRequestRedeem.sol";
import { SymbioticClaim } from "../../../contracts/actions/symbiotic/SymbioticClaim.sol";
import { SymbioticQueueFill } from "../../../contracts/actions/symbiotic/SymbioticQueueFill.sol";

import { BaseTest } from "../../utils/BaseTest.sol";
import { ActionsUtils } from "../../utils/ActionsUtils.sol";
import { SmartWallet } from "../../utils/SmartWallet.sol";
import { SymbioticEncode } from "../../utils/encode/SymbioticEncode.sol";
import { Addresses } from "../../utils/helpers/MainnetAddresses.sol";

contract SymbioticTestBase is BaseTest, ActionsUtils {
    /*//////////////////////////////////////////////////////////////////////////
                                    VARIABLES
    //////////////////////////////////////////////////////////////////////////*/
    address internal constant KEYROCK_USDC_VAULT = 0x007e0B8E99c6134E81A1eAAE754460E3202cB671;
    address internal constant KPK_USDC_VAULT = 0x8BcD746976885b5832bAD07B4921E3f2dD1D3703;

    uint256 internal constant DEPOSIT_AMOUNT_USDC = 10_000e6; // 10k USDC

    SmartWallet wallet;
    address walletAddr;
    address sender;

    address[] vaults;

    SymbioticRequestRedeem cut_SymbioticRequestRedeem;
    SymbioticClaim cut_SymbioticClaim;
    SymbioticQueueFill cut_SymbioticQueueFill;

    /*//////////////////////////////////////////////////////////////////////////
                                  SETUP FUNCTION
    //////////////////////////////////////////////////////////////////////////*/
    function setUp() public virtual override {
        forkFromEnv("");

        wallet = new SmartWallet(bob);
        sender = wallet.owner();
        walletAddr = wallet.walletAddr();

        cut_SymbioticRequestRedeem = new SymbioticRequestRedeem();
        cut_SymbioticClaim = new SymbioticClaim();
        cut_SymbioticQueueFill = new SymbioticQueueFill();

        vaults.push(KEYROCK_USDC_VAULT);
        vaults.push(KPK_USDC_VAULT);
    }

    /*//////////////////////////////////////////////////////////////////////////
                                     HELPERS
    //////////////////////////////////////////////////////////////////////////*/
    function getQueue(address _vault) internal view returns (ISymbioticWithdrawalQueue) {
        return ISymbioticWithdrawalQueue(ISymbioticVaultV2(_vault).withdrawalQueue());
    }

    /// @dev Buys USDC for the sender and deposits it into the vault, sender receives the shares
    function depositIntoVault(address _vault, uint256 _usdcAmount)
        internal
        returns (uint256 shares)
    {
        give(Addresses.USDC_ADDR, sender, _usdcAmount);
        approveAsSender(sender, Addresses.USDC_ADDR, _vault, _usdcAmount);

        prank(sender);
        shares = IERC4626(_vault).deposit(_usdcAmount, sender);
    }

    /// @dev Donates USDC directly to the vault to raise freeAssets() so the queue is fillable.
    /// @dev Note: totalAssets() is balance-inclusive, so the donation IS accrued as interest and
    /// @dev raises pps (and thereby pendingAssets) — it is not liquidity-only. See donationForFullFill.
    function donateToVault(address _vault, uint256 _usdcAmount) internal {
        give(Addresses.USDC_ADDR, charlie, _usdcAmount);
        prank(charlie);
        bool success = IERC20(Addresses.USDC_ADDR).transfer(_vault, _usdcAmount);
        assertTrue(success);
    }

    /// @dev USDC donation that covers all currently pending assets plus a buffer, so a subsequent
    /// @dev fill() can fill the whole queue including earlier live requests. The buffer must also
    /// @dev absorb the donation's own pps drift (donating raises pendingAssets by roughly
    /// @dev pendingAssets * donation / totalAssets), which 1000e6 covers while queues are small
    /// @dev relative to vault TVL — revisit if a test fills a queue comparable to totalAssets.
    function donationForFullFill(address _vault) internal view returns (uint256) {
        return IERC4626(_vault).previewRedeem(getQueue(_vault).pendingShares()) + 1000e6;
    }

    /// @dev Requests a redeem through the user's wallet, wallet receives the request NFT
    function requestRedeemViaWallet(address _vault, uint256 _shares)
        internal
        returns (uint256 tokenId)
    {
        approveAsSender(sender, _vault, walletAddr, _shares);

        tokenId = getQueue(_vault).totalRequests();

        bytes memory executeActionCallData = executeActionCalldata(
            SymbioticEncode.requestRedeem(_shares, _vault, sender, address(0)), false
        );
        wallet.execute(address(cut_SymbioticRequestRedeem), executeActionCallData, 0);
    }

    /// @dev Requests a redeem as the sender EOA directly on the queue, sender receives the NFT
    function requestRedeemAsSender(address _vault, uint256 _shares)
        internal
        returns (uint256 tokenId)
    {
        ISymbioticWithdrawalQueue queue = getQueue(_vault);
        approveAsSender(sender, _vault, address(queue), _shares);

        prank(sender);
        tokenId = queue.requestRedeem(_shares, sender);
    }
}
