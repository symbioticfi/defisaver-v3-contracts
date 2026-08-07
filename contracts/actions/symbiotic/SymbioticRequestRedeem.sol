// SPDX-License-Identifier: MIT
pragma solidity =0.8.24;

import { ActionBase } from "../ActionBase.sol";
import { TokenUtils } from "../../utils/token/TokenUtils.sol";
import { ISymbioticVaultV2 } from "../../interfaces/protocols/symbiotic/ISymbioticVaultV2.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

/// @title Requests a redeem of Symbiotic V2 vault shares through the vault's withdrawal queue
/// @notice Shares are pulled from the from address and locked inside the withdrawal queue,
/// @notice which mints an ERC-721 withdrawal request token to the receiver
/// @notice The vault itself is the ERC-20 share token, so shares need to be approved
/// @notice for user's wallet to pull them (vault address)
contract SymbioticRequestRedeem is ActionBase {
    using TokenUtils for address;

    /// @param shares - amount of vault shares to redeem, type(uint256).max for whole balance of from
    /// @param vault - address of the Symbiotic V2 vault (the vault is the share token)
    /// @param from - address from which to pull vault shares
    /// @param receiver - address that receives the ERC-721 withdrawal request, defaults to user's wallet
    struct Params {
        uint256 shares;
        address vault;
        address from;
        address receiver;
    }

    /// @inheritdoc ActionBase
    function executeAction(
        bytes memory _callData,
        bytes32[] memory _subData,
        uint8[] memory _paramMapping,
        bytes32[] memory _returnValues
    ) public payable virtual override returns (bytes32) {
        Params memory inputData = parseInputs(_callData);

        inputData.shares =
            _parseParamUint(inputData.shares, _paramMapping[0], _subData, _returnValues);
        inputData.vault =
            _parseParamAddr(inputData.vault, _paramMapping[1], _subData, _returnValues);
        inputData.from = _parseParamAddr(inputData.from, _paramMapping[2], _subData, _returnValues);
        inputData.receiver =
            _parseParamAddr(inputData.receiver, _paramMapping[3], _subData, _returnValues);

        (uint256 tokenId, bytes memory logData) = _requestRedeem(inputData);
        emit ActionEvent("SymbioticRequestRedeem", logData);
        return bytes32(tokenId);
    }

    /// @inheritdoc ActionBase
    function executeActionDirect(bytes memory _callData) public payable override {
        Params memory inputData = parseInputs(_callData);
        (, bytes memory logData) = _requestRedeem(inputData);
        logger.logActionDirectEvent("SymbioticRequestRedeem", logData);
    }

    /// @inheritdoc ActionBase
    function actionType() public pure virtual override returns (uint8) {
        return uint8(ActionType.STANDARD_ACTION);
    }

    //////////////////////////// ACTION LOGIC ////////////////////////////

    function _requestRedeem(Params memory _inputData)
        internal
        returns (uint256 tokenId, bytes memory logData)
    {
        address queue = ISymbioticVaultV2(_inputData.vault).withdrawalQueue();

        if (_inputData.receiver == address(0)) {
            _inputData.receiver = address(this);
        }

        _inputData.shares = _inputData.vault.pullTokensIfNeeded(_inputData.from, _inputData.shares);
        _inputData.vault.approveToken(queue, _inputData.shares);

        tokenId =
            ISymbioticWithdrawalQueue(queue).requestRedeem(_inputData.shares, _inputData.receiver);

        logData = abi.encode(_inputData, tokenId);
    }

    function parseInputs(bytes memory _callData) public pure returns (Params memory inputData) {
        inputData = abi.decode(_callData, (Params));
    }
}
