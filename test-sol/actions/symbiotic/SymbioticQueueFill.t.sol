// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import {
    ISymbioticWithdrawalQueue
} from "../../../contracts/interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

import { SymbioticTestBase } from "./SymbioticTestBase.t.sol";
import { SymbioticEncode } from "../../utils/encode/SymbioticEncode.sol";
import { Addresses } from "../../utils/helpers/MainnetAddresses.sol";

contract TestSymbioticQueueFill is SymbioticTestBase {
    /*//////////////////////////////////////////////////////////////////////////
                                      TESTS
    //////////////////////////////////////////////////////////////////////////*/
    function test_should_fill_queue() public {
        bool isDirect = false;

        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], isDirect);
        }
    }

    function test_should_fill_queue_direct_action() public {
        bool isDirect = true;

        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], isDirect);
        }
    }

    /// @notice Filling is liquidity-driven, so filling an already filled queue fills 0
    function test_should_fill_zero_on_already_filled_queue() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            address vault = vaults[i];
            ISymbioticWithdrawalQueue queue = getQueue(vault);

            uint256 shares = depositIntoVault(vault, DEPOSIT_AMOUNT_USDC);
            requestRedeemAsSender(vault, shares);

            donateToVault(vault, donationForFullFill(vault));
            _executeFill(vault, true);
            assertEq(queue.pendingShares(), 0);

            // second fill has nothing to fill and must not change queue balances
            uint256 queueUsdcBefore = balanceOf(Addresses.USDC_ADDR, address(queue));
            _executeFill(vault, true);
            assertEq(queue.pendingShares(), 0);
            assertEq(balanceOf(Addresses.USDC_ADDR, address(queue)), queueUsdcBefore);
        }
    }

    /*//////////////////////////////////////////////////////////////////////////
                                     HELPERS
    //////////////////////////////////////////////////////////////////////////*/
    function _baseTest(address _vault, bool _isDirect) internal {
        ISymbioticWithdrawalQueue queue = getQueue(_vault);

        uint256 shares = depositIntoVault(_vault, DEPOSIT_AMOUNT_USDC);
        uint256 tokenId = requestRedeemAsSender(_vault, shares);

        // requestRedeem sweeps pending liquidity itself, so part of the request
        // (or older live requests) may already be filled at this point
        uint256 pendingSharesBefore = queue.pendingShares();

        donateToVault(_vault, donationForFullFill(_vault));

        uint256 queueUsdcBefore = balanceOf(Addresses.USDC_ADDR, address(queue));

        _executeFill(_vault, _isDirect);

        // donation covers all pending assets, so the whole queue is filled
        assertEq(queue.pendingShares(), 0);

        if (pendingSharesBefore == 0) {
            // nothing was pending, fill was a no-op
            assertEq(balanceOf(Addresses.USDC_ADDR, address(queue)), queueUsdcBefore);
        } else {
            assertGt(balanceOf(Addresses.USDC_ADDR, address(queue)), queueUsdcBefore);
        }

        // our request is fully claimable either way
        (uint256 claimableAssets, uint256 claimableShares) = queue.claimable(tokenId);
        assertGt(claimableAssets, 0);
        assertEq(claimableShares, shares);
    }

    function _executeFill(address _vault, bool _isDirect) internal {
        bytes memory executeActionCallData =
            executeActionCalldata(SymbioticEncode.queueFill(_vault), _isDirect);
        wallet.execute(address(cut_SymbioticQueueFill), executeActionCallData, 0);
    }
}
