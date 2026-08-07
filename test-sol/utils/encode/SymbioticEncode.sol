// SPDX-License-Identifier: MIT
pragma solidity =0.8.24;

import {
    SymbioticRequestRedeem
} from "../../../contracts/actions/symbiotic/SymbioticRequestRedeem.sol";
import { SymbioticClaim } from "../../../contracts/actions/symbiotic/SymbioticClaim.sol";
import { SymbioticQueueFill } from "../../../contracts/actions/symbiotic/SymbioticQueueFill.sol";

library SymbioticEncode {
    function requestRedeem(uint256 _shares, address _vault, address _from, address _receiver)
        public
        pure
        returns (bytes memory params)
    {
        params = abi.encode(
            SymbioticRequestRedeem.Params({
                shares: _shares, vault: _vault, from: _from, receiver: _receiver
            })
        );
    }

    function claim(address _vault, uint256 _tokenId, address _to)
        public
        pure
        returns (bytes memory params)
    {
        params = abi.encode(SymbioticClaim.Params({ vault: _vault, tokenId: _tokenId, to: _to }));
    }

    function queueFill(address _vault) public pure returns (bytes memory params) {
        params = abi.encode(SymbioticQueueFill.Params({ vault: _vault }));
    }
}
